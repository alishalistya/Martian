//
//  PartAppearanceSystem.swift
//  Martian
//
//  Owns how a scattered part reads while it is hunted: an idle bob, a nudge in
//  scale once the user has it centred, and the haze parked behind it.
//

import ARKit
import RealityKit

struct PartAppearanceSystem: System {

    static var dependencies: [SystemDependency] {
        [.after(PartHuntSystem.self)]
    }

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        let camera = context.scene.firstComponent(ARPlacementSessionComponent.self)?
            .arView?.cameraTransform.translation

        for entity in context.scene.entities(with: PartComponent.self) {
            entity.updateComponent(PartComponent.self) { part in
                part.bobPhase += Float(context.deltaTime) * PartConfig.bobSpeed
                entity.position.y = part.baseHeight + sin(part.bobPhase) * PartConfig.bobAmplitude

                guard part.appliedHighlighted != part.isHighlighted else { return }

                entity.scale = SIMD3<Float>(repeating: part.isHighlighted ? PartConfig.highlightScale : 1)
                part.appliedHighlighted = part.isHighlighted
            }

            if let camera { Self.park(glowOf: entity, awayFrom: camera) }
        }
    }

    /// The haze billboards to face the camera, so its own plane always cuts
    /// through the part. Sliding it down the view direction puts the whole part
    /// in front of it instead, whichever side the user walks round to.
    private static func park(glowOf part: Entity, awayFrom camera: SIMD3<Float>) {
        guard let glow = part.descendant(named: PartComponent.Part.glow.rawValue) else { return }

        let centre = part.position(relativeTo: nil)
        let away = centre - camera
        guard simd_length(away) > .ulpOfOne else { return }

        let behind = centre + simd_normalize(away) * PartConfig.glowDepthOffset
        glow.position = part.convert(position: behind, from: nil)
    }
}
