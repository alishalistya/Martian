//
//  PartAppearanceSystem.swift
//  Martian
//
//  Owns how a scattered part reads while it is hunted: an idle bob, and a
//  nudge in scale once the user has it centred.
//

import RealityKit

struct PartAppearanceSystem: System {

    static var dependencies: [SystemDependency] {
        [.after(PartHuntSystem.self)]
    }

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        for entity in context.scene.entities(with: PartComponent.self) {
            entity.updateComponent(PartComponent.self) { part in
                part.bobPhase += Float(context.deltaTime) * PartConfig.bobSpeed
                entity.position.y = part.baseHeight + sin(part.bobPhase) * PartConfig.bobAmplitude

                guard part.appliedHighlighted != part.isHighlighted else { return }

                entity.scale = SIMD3<Float>(repeating: part.isHighlighted ? PartConfig.highlightScale : 1)
                part.appliedHighlighted = part.isHighlighted
            }
        }
    }
}
