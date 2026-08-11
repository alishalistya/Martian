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
        if content.components[ExplainStepComponent.self] == nil {
            content.components.set(ExplainStepComponent())
        }
        let path = await LightPathEntityFactory.make(sensorDistance: sensorDistance, reflectedColor: reflectedColor)
        for (index, ray) in path.incidentRays.enumerated() {
            content.addChild(ray)
            // Only animate now that the ray is part of the live ARView scene.
            // Small stagger so the 4 LEDs don't all snap on in perfect unison.
            LightRayAssetFactory.playShineIn(ray, delay: Double(index) * 0.08)
        }
        content.addChild(path.readingSpot)
        content.addChild(path.reflectedRay)
        return path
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
        sensorGroup = nil
        sensorContent = nil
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
