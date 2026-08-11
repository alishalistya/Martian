//
//  ReticleRaycastSystem.swift
//  Martian
//
//  Moves the placement reticle onto whatever surface the user is aiming at.
//

import ARKit
import RealityKit

struct ReticleRaycastSystem: System {

    private static let sessionQuery = EntityQuery(where: .has(ARPlacementSessionComponent.self))
    private static let reticleQuery = EntityQuery(where: .has(ReticleComponent.self))

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let session = context.scene.performQuery(Self.sessionQuery)
            .compactMap({ $0.components[ARPlacementSessionComponent.self] })
            .first
        else { return }

        let reading = Self.reading(for: session)

        if session.state.reticle != reading {
            session.state.reticle = reading
        }

        for entity in context.scene.performQuery(Self.reticleQuery) {
            Self.apply(reading, to: entity)
        }
    }

    private static func reading(for session: ARPlacementSessionComponent) -> ReticleReading {
        guard !session.isRaycastingSuspended, let arView = session.arView else {
            return .unavailable
        }

        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)

        if let result = raycast(in: arView, at: center, alignment: .horizontal) {
            return .surface(transform: result.worldTransform, isPlacementAllowed: true)
        }
        if let result = raycast(in: arView, at: center, alignment: .vertical) {
            return .surface(transform: result.worldTransform, isPlacementAllowed: false)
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

    private static func apply(_ reading: ReticleReading, to entity: Entity) {
        guard var reticle = entity.components[ReticleComponent.self] else { return }

        switch reading {
        case .unavailable:
            entity.isEnabled = false

        case let .surface(transform, isPlacementAllowed):
            entity.transform = Transform(matrix: transform)
            entity.isEnabled = true

            if reticle.isPlacementAllowed != isPlacementAllowed {
                reticle.isPlacementAllowed = isPlacementAllowed
                entity.components.set(reticle)
            }
        }
    }
}
