//
//  ZoomSystem.swift
//  Martian
//

import RealityKit

struct ZoomSystem: System {
    static let query = EntityQuery(where: .has(ZoomableComponent.self))

    init(scene: RealityKit.Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.performQuery(Self.query) {
            guard let component = entity.components[ZoomableComponent.self], !component.isAnimating else { continue }
            entity.transform.scale = SIMD3(repeating: component.scale)
        }
    }
}
