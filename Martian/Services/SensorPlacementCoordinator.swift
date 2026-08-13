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
    private var timelineScene: Entity?
    private var timelineBaseline: StepTimelineFactory.SceneBaseline?
    private var lightPath: LightPathEntities?

    /// Step 3 is built in code from the RCP assets rather than played from an authored
    /// timeline, so the number of bars getting through each filter colour can follow the
    /// locked reading.
    private var lockedReading: RGBReading?
    private var bayerStep: BayerFilterStepEntities?
    private let bayerAnimator = BayerStepAnimator()

    private var rotationRecognizer: UIPanGestureRecognizer?
    private var scaleRecognizer: UIPinchGestureRecognizer?

    private var scaleAtStart: Float = 1

    var contentEntity: Entity? { sensorContent }

    func place(color: RGBReading, sensorDistance: Float, at transform: simd_float4x4, pixelBuffer: CVPixelBuffer?, in arView: ARView) async throws {
        self.arView = arView
        let arAnchor = ARAnchor(name: "colorSensor", transform: transform)
        arView.session.add(anchor: arAnchor)
        trackedARAnchor = arAnchor

        let anchor = AnchorEntity(anchor: arAnchor)

        let content = Entity()
        let body = try await SensorEntityFactory.make(color: color, sensorDistance: sensorDistance)
        content.addChild(body)
        content.addChild(makeSnapshotPlane(from: pixelBuffer))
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

        installGestures(on: arView)
    }

    func showLightPath(reflectedColor: RGBReading, sensorDistance: Float) async -> LightPathEntities? {
        guard let content = sensorContent else { return nil }
        lockedReading = reflectedColor
        if content.components[ExplainStepComponent.self] == nil {
            content.components.set(ExplainStepComponent())
        }
        let path = await LightPathEntityFactory.make(sensorDistance: sensorDistance, reflectedColor: reflectedColor)
        for ray in path.incidentRays {
            content.addChild(ray)
        }
        content.addChild(path.readingSpot)
        content.addChild(path.reflectedRay)
        lightPath = path
        // The shine loop is Step 1's animation, so it's started by `applyExplainStep`
        // rather than here - otherwise it would run through every step.
        return path
    }

    /// Loads the "BayerFilterAnimation" Reality Composer Pro scene (once) and attaches it
    /// under the sensor content, so its authored Timelines (Step2, Step4, ...) can be played.
    func loadStepTimelines() async {
        guard timelineScene == nil, let content = sensorContent else { return }
        do {
            let scene = try await StepTimelineFactory.loadScene()
            content.addChild(scene)
            timelineScene = scene
            // Snapshot the authored pose before anything touches it, so every step can be
            // replayed from a clean start instead of from a half-finished Timeline.
            timelineBaseline = StepTimelineFactory.captureBaseline(of: scene)
            // Hide every Step*Components group until a step actually activates one -
            // otherwise everything the scene contains shows up at once.
            StepTimelineFactory.showOnlyStepComponents(0, in: scene)
        } catch {
            print("SensorPlacementCoordinator: failed to load step timelines - \(error)")
        }
    }

    /// Makes the scene reflect `step`: shows only that step's Step*Components group, runs
    /// Step 1's procedural light-ray loop only while Step 1 is current, and plays the
    /// mapped Reality Composer Pro Timeline (looping) for the steps that have one.
    func applyExplainStep(_ step: Int) {
        applyLightRayLoop(forStep: step)

        guard let scene = timelineScene else { return }

        // Stop whatever the previous step was running before re-filtering, so a
        // half-finished Timeline can't keep mutating entities for a step we've left.
        StepTimelineFactory.stopAllTimelines(in: scene)

        // Rewind to the authored pose. Without this, a step interrupted part-way leaves its
        // entities mid-animation and replaying it tweens out of that stale pose instead of
        // running the step from the beginning.
        if let baseline = timelineBaseline {
            StepTimelineFactory.restoreBaseline(baseline, in: scene)
        }

        StepTimelineFactory.showOnlyStepComponents(step, in: scene)

        applyBayerStep(step, in: scene)

        guard let name = Self.timelineName(for: step) else { return }
        do {
            try StepTimelineFactory.playTimeline(named: name, on: scene, looping: true)
        } catch {
            let libraries = StepTimelineFactory.debugFindAnimationLibraries(in: scene)
            print("SensorPlacementCoordinator: failed to play timeline \(name) - \(error). Animation library entries: \(libraries)")
        }
    }

    /// Step 3 is generated from the locked RGB reading the first time it's shown, then
    /// started and stopped as the user moves through the steps.
    ///
    /// The build is deferred to here (rather than done at load) because it needs the colour
    /// captured by "Lock Surface", which isn't known when the scene is first loaded.
    private func applyBayerStep(_ step: Int, in scene: Entity) {
        guard step == 3 else {
            bayerAnimator.stop()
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
        bayerAnimator.start(bayerStep)
    }

    /// How many bars get through per filter colour for the locked reading — useful for
    /// driving the Step 3 caption text.
    func bayerPassCounts() -> [BayerCellFilter: Int] {
        guard let cells = bayerStep?.cells else { return [:] }
        var counts: [BayerCellFilter: Int] = [:]
        for cell in cells where cell.passesLight {
            counts[cell.filter, default: 0] += 1
        }
        return counts
    }

    /// The incident light rays are Step 1's animation, so their loop runs only while
    /// Step 1 is the current step and is stopped on every other step.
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
        bayerStep = nil
        lockedReading = nil

        sensorGroup = nil
        sensorContent = nil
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
