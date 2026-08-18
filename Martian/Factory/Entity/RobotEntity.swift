//
//  RobotEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//  Builds the robot. Geometry only — no per-state appearance.
//

import RealityKit
import UIKit

enum RobotEntity {

    /// The robot prim, sized to `RobotConfig.targetHeight`, or a placeholder box.
    static func make() async -> Entity {
        guard let mesh = await MartianScene.loadPrim(MartianScene.robot) else {
            return makePlaceholder()
        }
        return wrap(mesh)
    }

    static func makePlaceholder() -> Entity {
        let size: SIMD3<Float> = [0.15, 0.25, 0.15]
        var material = SimpleMaterial()
        material.color = .init(tint: UIColor.systemBlue.withAlphaComponent(0.85))

        let visual = ModelEntity(
            mesh: .generateBox(size: size, cornerRadius: 0.01),
            materials: [material]
        )
        visual.position.y = size.y / 2

        return wrap(visual, isNormalized: true)
    }

    /// Plays the asset's looping idle, if it has one.
    static func loopIdleAnimation(on robot: Entity) {
        guard let (target, idle) = findIdleAnimation(in: robot) else { return }
        target.playAnimation(idle.repeat(duration: .infinity))
    }

    /// Wraps the content in a root at identity, normalising the child instead.
    private static func wrap(_ content: Entity, isNormalized: Bool = false) -> Entity {
        let root = Entity()
        root.name = "Robot"
        root.addChild(content)

        if !isNormalized {
            content.scaleToHeight(RobotConfig.targetHeight, in: root)
            content.seatOnGround(in: root)
        }

        root.generateCollisionShapes(recursive: true)
        root.components.set(RobotComponent())
        root.components.set(
            TapPromptComponent(
                lift: RobotConfig.tapPromptLift,
                side: RobotConfig.tapPromptSide
            )
        )

        return root
    }

    private static func findIdleAnimation(in entity: Entity) -> (Entity, AnimationResource)? {
        if let library = entity.components[AnimationLibraryComponent.self],
           let idle = library.animations["Idle"] {
            return (entity, idle)
        }
        for child in entity.children {
            if let match = findIdleAnimation(in: child) {
                return match
            }
        }
        return nil
    }
}
