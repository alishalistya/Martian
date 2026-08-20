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
                    || reticle.appliedVerticalSurface != reticle.isOnVerticalSurface
            else { continue }

            Self.paint(entity,
                       isPlacementAllowed: reticle.isPlacementAllowed,
                       isOnVerticalSurface: reticle.isOnVerticalSurface)
            entity.updateComponent(ReticleComponent.self) {
                $0.appliedPlacementAllowed = $0.isPlacementAllowed
                $0.appliedVerticalSurface = $0.isOnVerticalSurface
            }
        }
    }

    private static func paint(_ reticle: Entity, isPlacementAllowed: Bool, isOnVerticalSurface: Bool) {
        for child in reticle.children {
            guard let model = child as? ModelEntity,
                  let part = ReticleComponent.Part(rawValue: child.name)
            else { continue }

            var material = UnlitMaterial()
            material.color = .init(tint: color(for: part,
                                               isPlacementAllowed: isPlacementAllowed,
                                               isOnVerticalSurface: isOnVerticalSurface))
            // The marker's faces point along the surface normal, and an estimated
            // wall's can point either way — cull nothing, or it vanishes on a wall.
            material.faceCulling = isOnVerticalSurface ? .none : .back
            model.model?.materials = [material]
        }
    }

    private static func color(
        for part: ReticleComponent.Part,
        isPlacementAllowed: Bool,
        isOnVerticalSurface: Bool
    ) -> UIColor {
        let base: UIColor = isPlacementAllowed ? .white : .systemRed

        // A wall is seen at a sharper angle than a table, so the marker reads
        // thinner there; carry more of it to keep it as legible.
        let boost: CGFloat = isOnVerticalSurface ? ReticleConfig.verticalOpacityBoost : 0

        switch part {
        case .ring:
            return base.withAlphaComponent(min((isPlacementAllowed ? 0.7 : 0.75) + boost, 1))
        case .dash:
            return base.withAlphaComponent(min(0.95 + boost, 1))
        case .dot:
            return base.withAlphaComponent(min(0.9 + boost, 1))
        }
    }
}
