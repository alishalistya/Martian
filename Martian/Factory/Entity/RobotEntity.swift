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
        guard let (target, idle) = findAnimation(named: "Idle", in: robot) else { return }
        target.playAnimation(idle.repeat(duration: .infinity))
    }

    /// Swaps the robot's model for the authored `robot_assemble` prim — the
    /// robot and the color sensor in one rig — and plays the clip that fits one
    /// into the other, returning how long it runs. The robot-only clip drives
    /// no sensor, so the ending has to be played on the prim that carries both.
    ///
    /// The root is kept: it holds `RobotComponent` and the world transform the
    /// scene has been moving all mission, so nothing outside notices the swap.
    static func playSensorAttach(on robot: Entity) async -> TimeInterval {
        guard let rig = await MartianScene.loadPrim(MartianScene.robotAssemble) else {
            return playAssembleAnimation(on: robot)
        }

        robot.stopAllAnimations(recursive: true)
        for child in robot.children.map({ $0 }) {
            child.removeFromParent()
        }
        robot.addChild(rig)

        // Only the prim's place in the authoring scene is dropped; its baked
        // rotation and unit scale are corrections and are multiplied into.
        rig.position = .zero
        if let subject = rig.findEntity(named: MartianScene.robotAssembleRig) {
            rig.scaleToHeight(RobotConfig.targetHeight, measuring: subject, in: robot)
            rig.seatOnGround(measuring: subject, in: robot)
        } else {
            rig.scaleToHeight(RobotConfig.targetHeight, in: robot)
            rig.seatOnGround(in: robot)
        }

        guard let (target, attach) = findAnimation(
            named: MartianScene.robotAssembleSubtree,
            in: rig
        ) ?? rig.availableAnimations.first.map({ (rig, $0) }) else {
            return RobotConfig.assembleAnimationDuration
        }

        target.playAnimation(attach)

        let duration = attach.definition.duration
        return duration.isFinite && duration > 0 ? duration : RobotConfig.assembleAnimationDuration
    }

    /// Plays the assemble clip authored on the robot, returning how long it
    /// runs. The idle is stopped first: the two clips drive the same rig from
    /// different entities and would otherwise fight over it.
    @discardableResult
    static func playAssembleAnimation(on robot: Entity) -> TimeInterval {
        guard let (target, assemble) = findAnimation(
            named: MartianScene.robotAssembleAnimation,
            in: robot
        ) else {
            return RobotConfig.assembleAnimationDuration
        }

        robot.stopAllAnimations(recursive: true)
        target.playAnimation(assemble)

        // The clip is authored looping, so the controller's own duration is
        // infinite; the definition still carries one pass of it.
        let duration = assemble.definition.duration
        return duration.isFinite && duration > 0 ? duration : RobotConfig.assembleAnimationDuration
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

    /// The named clip and whichever entity's library carries it.
    private static func findAnimation(
        named name: String,
        in entity: Entity
    ) -> (Entity, AnimationResource)? {
        if let library = entity.components[AnimationLibraryComponent.self],
           let animation = library.animations[name] {
            return (entity, animation)
        }
        for child in entity.children {
            if let match = findAnimation(named: name, in: child) {
                return match
            }
        }
        return nil
    }
}
