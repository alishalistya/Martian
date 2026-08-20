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
            Self.apply(reading, to: entity, stylesVerticalSurface: session.acceptsAnyAlignment)
        }
    }

    // Raycasts from the screen centre: horizontal is placeable, vertical is not,
    // unless the session takes any alignment — then a wall is as good as a table.
    private static func reading(for session: ARPlacementSessionComponent) -> ReticleReading {
        guard !session.isRaycastingSuspended, let arView = session.arView else {
            return .unavailable
        }

        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)

        // One `.any` query rather than horizontal-first: an estimated horizontal
        // plane answers on a wall too, so probing that way never sees the wall.
        if session.acceptsAnyAlignment {
            guard let result = raycast(in: arView, at: center, alignment: .any) else {
                return .unavailable
            }
            return .surface(transform: upright(result.worldTransform), isPlacementAllowed: true)
        }

        if let result = raycast(in: arView, at: center, alignment: .horizontal) {
            return .surface(transform: result.worldTransform, isPlacementAllowed: true)
        }
        if let result = raycast(in: arView, at: center, alignment: .vertical) {
            return .surface(transform: result.worldTransform, isPlacementAllowed: false)
        }
        return .unavailable
    }

    /// A wall's raycast rolls arbitrarily about its normal, which leaves the
    /// marker — and anything placed from this reading — lying at a random angle.
    private static func upright(_ transform: simd_float4x4) -> simd_float4x4 {
        let normal = WorldGeometry.surfaceNormal(of: transform)
        guard WorldGeometry.isVertical(normal),
              let rotation = WorldGeometry.uprightRotation(onSurfaceWith: normal)
        else { return transform }

        var pose = Transform(matrix: transform)
        pose.rotation = rotation
        return pose.matrix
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
    private static func apply(
        _ reading: ReticleReading,
        to entity: Entity,
        stylesVerticalSurface: Bool
    ) {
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

            // Only the reticle that accepts walls is drawn as standing on one;
            // the robot's rejects them and keeps its flat state.
            let isVertical = stylesVerticalSurface
                && WorldGeometry.isVertical(WorldGeometry.surfaceNormal(of: transform))

            if reticle.isPlacementAllowed != isPlacementAllowed || reticle.isOnVerticalSurface != isVertical {
                entity.updateComponent(ReticleComponent.self) {
                    $0.isPlacementAllowed = isPlacementAllowed
                    $0.isOnVerticalSurface = isVertical
                }
            }
        }
    }
}
