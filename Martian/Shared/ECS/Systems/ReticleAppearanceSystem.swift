//
//  ReticleAppearanceSystem.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Repaints the placement reticle when its validity changes.
//

import RealityKit

struct ReticleAppearanceSystem: System {

    static var dependencies: [SystemDependency] {
        [.after(ReticleRaycastSystem.self)]
    }

    private static let query = EntityQuery(where: .has(ReticleComponent.self))

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.performQuery(Self.query) {
            guard var reticle = entity.components[ReticleComponent.self],
                  reticle.appliedPlacementAllowed != reticle.isPlacementAllowed
            else { continue }

            ReticleEntity.updateAppearance(of: entity, isPlacementAllowed: reticle.isPlacementAllowed)

            reticle.appliedPlacementAllowed = reticle.isPlacementAllowed
            entity.components.set(reticle)
        }
    }
}
