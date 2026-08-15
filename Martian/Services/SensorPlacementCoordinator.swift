//
//  SensorPlacementCoordinator.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit
import Combine

final class SensorPlacementCoordinator {
    private weak var arView: ARView?
    private var trackedARAnchor: ARAnchor?
    private var sensorAnchor: AnchorEntity?
    private var sensorGroup: ModelEntity?
    private var sensorContent: Entity?
    private var sensorBody: Entity?
    private var surfacePlane: Entity?
    private var timelineScene: Entity?
    private var timelineBaseline: StepTimelineFactory.SceneBaseline?
    private var lightPath: LightPathEntities?

    // for step 3
    private var lockedReading: RGBReading?
    private var bayerStep: BayerFilterStepEntities?
    private let bayerAnimator = BayerStepAnimator()

    private var rotationRecognizer: UIPanGestureRecognizer?
    private var scaleRecognizer: UIPinchGestureRecognizer?

    private var scaleAtStart: Float = 1

    var onZoomGesture: (() -> Void)?
    var onRotateGesture: (() -> Void)?

    var contentEntity: Entity? { sensorContent }

    func place(sensorDistance: Float, at transform: simd_float4x4, pixelBuffer: CVPixelBuffer?, in arView: ARView) async throws {
        self.arView = arView
        let arAnchor = ARAnchor(name: "colorSensor", transform: transform)
        arView.session.add(anchor: arAnchor)
        trackedARAnchor = arAnchor

        let anchor = AnchorEntity(anchor: arAnchor)

        let content = Entity()
        let body = try await SensorEntityFactory.make(sensorDistance: sensorDistance)
        let plane = makeSnapshotPlane(from: pixelBuffer)
        content.addChild(body)
        content.addChild(plane)
        content.components.set(ZoomableComponent())

        let center = content.visualBounds(relativeTo: content).center

        let group = ModelEntity()
        group.components.set(RotatableComponent())
        content.position = -center
        group.addChild(content)
        group.position = center

        anchor.addChild(group)
        arView.scene.addAnchor(anchor)

        sensorAnchor = anchor
        sensorGroup = group
        sensorContent = content
        sensorBody = body
        surfacePlane = plane

        installGestures(on: arView)
    }

    func showLightPath(reflectedColor: RGBReading) async -> LightPathEntities? {
        guard let content = sensorContent else { return nil }
        lockedReading = reflectedColor
        if content.components[ExplainStepComponent.self] == nil {
            content.components.set(ExplainStepComponent())
        }
        let path = await LightPathEntityFactory.make()
        for ray in path.incidentRays {
            content.addChild(ray)
        }
        lightPath = path
        return path
    }

    // load BayerFilterAnimation from RCP
    func loadStepTimelines() async {
        guard timelineScene == nil, let content = sensorContent else { return }
        do {
            let scene = try await StepTimelineFactory.loadScene()
            content.addChild(scene)
            timelineScene = scene
            timelineBaseline = StepTimelineFactory.captureBaseline(of: scene)
            StepTimelineFactory.showOnlyStepComponents(0, in: scene)
        } catch {
            print("SensorPlacementCoordinator: failed to load step timelines - \(error)")
        }
    }

    static var stepsHidingSensor: Set<Int> = []

    func applyExplainStep(_ step: Int) {
        applyLightRayLoop(forStep: step)

        let showsSensor = !Self.stepsHidingSensor.contains(step)
        sensorBody?.isEnabled = showsSensor
        surfacePlane?.isEnabled = showsSensor

        guard let scene = timelineScene else { return }
        StepTimelineFactory.stopAllTimelines(in: scene)

        if let baseline = timelineBaseline {
            StepTimelineFactory.restoreBaseline(baseline, in: scene)
        }

        StepTimelineFactory.showOnlyStepComponents(step, in: scene)
        StepTimelineFactory.applyHiddenEntities(forStep: step, in: scene)

        applyBayerStep(step, in: scene)

        LightWaveStageFactory.apply(forStep: step, in: scene, reading: lockedReading)

        if step == 3 {
            RGBWaveFactory.apply(in: scene, reading: lockedReading)
        } else {
            RGBWaveFactory.cancelReveal()
        }

        if step == 4 {
            Step4StageFactory.apply(in: scene, reading: lockedReading)
        } else {
            Step4StageFactory.cancelPhotodiode()
        }

        StepTimelineFactory.applySceneVisibility(forStep: step, in: scene)

        guard let name = Self.timelineName(for: step) else { return }
        do {
            try StepTimelineFactory.playTimeline(named: name, on: scene, looping: true)
        } catch {
            let libraries = StepTimelineFactory.debugFindAnimationLibraries(in: scene)
            print("SensorPlacementCoordinator: failed to play timeline \(name) - \(error). Animation library entries: \(libraries)")
        }
    }

    private func applyBayerStep(_ step: Int, in scene: Entity) {
        guard step == 3 else {
            bayerAnimator.stop()
            BayerFilterStepFactory.cancelEntranceAnimations()
            BayerFilterStepFactory.clearFilterRestBounds()
            return
        }

        if bayerStep == nil {
            guard let reading = lockedReading else { return }
            do {
                bayerStep = try BayerFilterStepFactory.make(reading: reading, in: scene)
            } catch {
                print("SensorPlacementCoordinator: failed to build Step 3 - \(error)")
                return
            }
        }

        guard let bayerStep else { return }
        BayerFilterStepFactory.applyGroupVisibility(in: scene)
        BayerFilterStepFactory.playEntranceAnimations(in: scene)
        bayerAnimator.start(bayerStep, after: BayerFilterStepFactory.barStartDelay)
    }

    func bayerPassCounts() -> [BayerCellFilter: Int] {
        guard let cells = bayerStep?.cells else { return [:] }
        var counts: [BayerCellFilter: Int] = [:]
        for cell in cells where cell.passesLight {
            counts[cell.filter, default: 0] += 1
        }
        return counts
    }

    private func applyLightRayLoop(forStep step: Int) {
        guard let rays = lightPath?.incidentRays else { return }
        for ray in rays {
            if step == 1 {
                LightRayAssetFactory.playShineInLoop(ray)
            } else {
                LightRayAssetFactory.stopShineLoop(ray)
            }
        }
    }

    private static func timelineName(for step: Int) -> String? {
        switch step {
        case 2: return "Step2"
        case 4: return "Step4"
        default: return nil
        }
    }

    func remove(from arView: ARView) {
        if let anchor = sensorAnchor {
            arView.scene.removeAnchor(anchor)
            sensorAnchor = nil
        }
        if let pinch = scaleRecognizer {
            arView.removeGestureRecognizer(pinch)
            scaleRecognizer = nil
        }
        if let rotate = rotationRecognizer {
            arView.removeGestureRecognizer(rotate)
            rotationRecognizer = nil
        }
        if let arAnchor = trackedARAnchor {
            arView.session.remove(anchor: arAnchor)
            trackedARAnchor = nil
        }
        if let rays = lightPath?.incidentRays {
            for ray in rays {
                LightRayAssetFactory.stopShineLoop(ray)
                LightRayAssetFactory.forgetShineLoop(ray)
            }
        }
        bayerAnimator.stop()
        BayerFilterStepFactory.cancelEntranceAnimations()
        bayerStep = nil
        lockedReading = nil

        sensorGroup = nil
        sensorContent = nil
        sensorBody = nil
        surfacePlane = nil
        timelineScene = nil
        timelineBaseline = nil
        lightPath = nil
    }

    private func makeSnapshotPlane(from pixelBuffer: CVPixelBuffer?) -> ModelEntity {
        if let pixelBuffer, let texture = try? SurfaceSnapshotService.makeSnapshotTexture(from: pixelBuffer) {
            return SurfaceSnapshotEntity.make(texture: texture)
        }

        let entity = ModelEntity(mesh: .generatePlane(width: 0.012, depth: 0.012),
                                  materials: [RingMaterialFactory.makeRingMaterial(color: .green)])
        entity.position = [0, 0.001, 0]
        return entity
    }

    private func installGestures(on arView: ARView) {
        let rotate = UIPanGestureRecognizer(
            target: self,
            action: #selector(handleRotate(_:))
        )
        rotate.minimumNumberOfTouches = 1
        rotate.maximumNumberOfTouches = 1
        arView.addGestureRecognizer(rotate)
        rotationRecognizer = rotate

        let pinch = UIPinchGestureRecognizer(
            target: self,
            action: #selector(handleScale(_:))
        )
        arView.addGestureRecognizer(pinch)
        scaleRecognizer = pinch
    }

    @objc private func handleScale(_ g: UIPinchGestureRecognizer) {
        if g.state == .changed { onZoomGesture?() }
        guard let content = sensorContent else { return }
        switch g.state {
        case .began:
            scaleAtStart = content.components[ZoomableComponent.self]?.scale ?? 1
        case .changed:
            let gain = content.components[ZoomableComponent.self]?.gain ?? 2.2
            let s = scaleAtStart * pow(Float(g.scale), gain)
            content.components[ZoomableComponent.self]?.scale = s
        default:
            break
        }
    }

    @objc private func handleRotate(_ g: UIPanGestureRecognizer) {
        if g.state == .changed { onRotateGesture?() }
        guard let group = sensorGroup else { return }
        let t = g.translation(in: g.view)
        let factor: Float = .pi / 180 * 0.4 // sensitivity

        // horizontal swipe
        let yaw   = simd_quatf(
            angle: Float(t.x) * factor,
            axis: [0, 1, 0]
        )

        // vertical swipe
        let pitch = simd_quatf(
            angle: Float(t.y) * factor,
            axis: [1, 0, 0]
        )

        let current = group.components[RotatableComponent.self]?.rotation ?? group.transform.rotation
        group.components[RotatableComponent.self]?.rotation = yaw * pitch * current
        g.setTranslation(.zero, in: g.view)
    }

    func setZoom(_ scale: Float, animated: Bool = true) {
        guard let content = sensorContent else { return }
        var t = content.transform
        t.scale = SIMD3(repeating: scale)
        if animated, let parent = content.parent {
            content.components[ZoomableComponent.self]?.isAnimating = true
            content.move(to: t, relativeTo: parent, duration: 0.4, timingFunction: .easeInOut)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak content] in
                content?.components[ZoomableComponent.self]?.scale = scale
                content?.components[ZoomableComponent.self]?.isAnimating = false
            }
        } else {
            content.transform = t
            content.components[ZoomableComponent.self]?.scale = scale
        }
    }
}
