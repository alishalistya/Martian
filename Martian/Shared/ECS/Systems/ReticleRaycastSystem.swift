//
//  ReticleRaycastSystem.swift
//  Martian
//
//  Moves the placement reticle onto whatever surface the user is aiming at.
//

import ARKit
import RealityKit

struct ReticleRaycastSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let session = context.scene.firstComponent(ARPlacementSessionComponent.self) else { return }

        let reading = Self.reading(for: session)

        if session.readings.reticle != reading {
            session.readings.reticle = reading
        }

        for entity in context.scene.entities(with: ReticleComponent.self) {
            Self.apply(reading, to: entity)
        }
    }

    // Raycasts from the screen centre: horizontal is placeable, vertical is not.
    private static func reading(for session: ARPlacementSessionComponent) -> ReticleReading {
        guard !session.isRaycastingSuspended, let arView = session.arView else {
            return .unavailable
        }

        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)

        if let result = raycast(in: arView, at: center, alignment: .horizontal) {
            return .surface(transform: result.worldTransform, isPlacementAllowed: true)
        }
        if let result = raycast(in: arView, at: center, alignment: .vertical) {
            return .surface(transform: result.worldTransform,
                            isPlacementAllowed: session.acceptsAnyAlignment)
        }
        return .unavailable
    }

    private static func raycast(
        in arView: ARView,
        at point: CGPoint,
        alignment: ARRaycastQuery.TargetAlignment
    ) -> ARRaycastResult? {
        guard let query = arView.makeRaycastQuery(from: point, allowing: .estimatedPlane, alignment: alignment) else {
            return nil
        }
        return arView.session.raycast(query).first
    }

    // Parks the marker on the hit, or hides it when there is none.
    private static func apply(_ reading: ReticleReading, to entity: Entity) {
        guard let reticle = entity.components[ReticleComponent.self] else { return }

        switch reading {
        case .unavailable:
            entity.isEnabled = false

        case let .surface(transform, isPlacementAllowed):
            // Pose comes from the raycast; the marker's size is the scene's call.
            var pose = Transform(matrix: transform)
            pose.scale = entity.scale
            entity.transform = pose
            entity.isEnabled = true

            if reticle.isPlacementAllowed != isPlacementAllowed {
                entity.updateComponent(ReticleComponent.self) { $0.isPlacementAllowed = isPlacementAllowed }
            }
        }
    }
}
