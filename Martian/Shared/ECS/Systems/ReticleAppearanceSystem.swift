//
//  ReticleAppearanceSystem.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Repaints the placement reticle when its validity changes.
//

import RealityKit
import UIKit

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

            Self.paint(entity, isPlacementAllowed: reticle.isPlacementAllowed)

            reticle.appliedPlacementAllowed = reticle.isPlacementAllowed
            entity.components.set(reticle)
        }
    }

    private static func paint(_ reticle: Entity, isPlacementAllowed: Bool) {
        for child in reticle.children {
            guard let model = child as? ModelEntity,
                  let part = ReticleComponent.Part(rawValue: child.name)
            else { continue }

            var material = UnlitMaterial()
            material.color = .init(tint: color(for: part, isPlacementAllowed: isPlacementAllowed))
            model.model?.materials = [material]
        }
    }

    private static func color(for part: ReticleComponent.Part, isPlacementAllowed: Bool) -> UIColor {
        let base: UIColor = isPlacementAllowed ? .white : .systemRed

        switch part {
        case .ring:
            return base.withAlphaComponent(isPlacementAllowed ? 0.7 : 0.75)
        case .dash:
            return base.withAlphaComponent(0.95)
        case .dot:
            return base.withAlphaComponent(0.9)
        }
    }
}
