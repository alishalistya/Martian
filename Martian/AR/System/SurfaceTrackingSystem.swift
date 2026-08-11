//
//  SurfaceTrackingSystem.swift
//  Martian
//

import RealityKit

struct SurfaceTrackingSystem: System {
    static let query = EntityQuery(where: .has(SurfaceTrackingComponent.self))

    init(scene: RealityKit.Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.performQuery(Self.query) {
            guard let component = entity.components[SurfaceTrackingComponent.self] else { continue }
            guard component.isTracking, let transform = component.currentTransform else {
                entity.isEnabled = false
                continue
            }
            entity.isEnabled = true
            entity.setTransformMatrix(transform, relativeTo: nil)
        }
    }
}
