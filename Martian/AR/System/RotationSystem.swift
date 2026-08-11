//
//  RotationSystem.swift
//  Martian
//

import RealityKit

struct RotationSystem: System {
    static let query = EntityQuery(where: .has(RotatableComponent.self))

    init(scene: RealityKit.Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.performQuery(Self.query) {
            guard let component = entity.components[RotatableComponent.self] else { continue }
            entity.transform.rotation = component.rotation
        }
    }
}
