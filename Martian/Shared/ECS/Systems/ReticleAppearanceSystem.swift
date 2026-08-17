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

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.entities(with: ReticleComponent.self) {
            guard let reticle = entity.components[ReticleComponent.self],
                  reticle.appliedPlacementAllowed != reticle.isPlacementAllowed
            else { continue }

            Self.paint(entity, isPlacementAllowed: reticle.isPlacementAllowed)
            entity.updateComponent(ReticleComponent.self) {
                $0.appliedPlacementAllowed = $0.isPlacementAllowed
            }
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
