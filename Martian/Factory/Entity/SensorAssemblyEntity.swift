//
//  SensorAssemblyEntity.swift
//  Martian
//
//  Builds the colour sensor the parts assemble back into, on the board.
//

import Foundation
import RealityKit

enum SensorAssemblyEntity {

    /// The whole sensor, built once with every part in its authored place and
    /// each one switched off until it is dropped onto the board.
    ///
    /// The parts are *not* normalised one by one: each prim's transform in the
    /// shared scene is where that component belongs in the finished sensor —
    /// which is why the scene's own `Color_Sensor__Completed_` is inactive, the
    /// eight hunted prims standing in for it. Keeping those transforms and
    /// sizing the group as a whole is what reassembles it.
    static func make() async -> Entity {
        let root = Entity()
        root.name = "SensorAssembly"

        let content = Entity()
        root.addChild(content)

        let scene = await MartianScene.loadScene()
        let prims = scene.map { MartianScene.detach(PartKind.allCases.flatMap(\.prims), from: $0) } ?? [:]

        for kind in PartKind.allCases {
            let group = Entity()
            group.name = "AssembledPart-\(kind.rawValue)"
            for prim in kind.prims {
                guard let entity = prims[prim] else { continue }
                group.addChild(entity)
            }

            group.components.set(AssembledPartComponent(kind: kind))
            content.addChild(group)
        }

        // Measured with everything still on, so the sensor keeps one size
        // however many of its parts are showing. The filter joins afterwards:
        // it stands in for four parts already counted here.
        content.scaleToLongestExtent(BoardConfig.assemblySize, in: root)
        content.centerPivot(in: root)
        content.seatOnGround(in: root)

        if let scene { addBayerFilter(from: scene, to: content) }

        for group in content.children {
            group.isEnabled = false
        }
        return root
    }

    /// Adds the merged Bayer filter, which sits on the photodiode.
    ///
    /// What is left of the scene is pruned down to the chain that reaches the
    /// filter, so it keeps the parents its authored transform and its timeline
    /// are written against; the scene's root is then wrapped in a frame that
    /// cancels its own transform, which is the same thing the detached parts
    /// got by leaving it behind. All of that goes inside one more frame that
    /// fits it to the photodiode, because the authored pose is written against
    /// the completed sensor prim, in a frame the hunted parts are not in.
    private static func addBayerFilter(from scene: Entity, to content: Entity) {
        guard let filter = scene.findEntity(named: MartianScene.bayerFilterGroup) else { return }
        prune(scene, toChainReaching: filter)
        filter.findEntity(named: MartianScene.bayerFilterLight)?.removeFromParent()

        let frame = Entity()
        frame.transform = Transform(matrix: scene.transform.matrix.inverse)
        frame.addChild(scene)

        let fit = Entity()
        fit.name = "AssembledBayerFilter"
        fit.addChild(frame)
        fit.components.set(BayerFilterComponent(resting: filter.transform))
        content.addChild(fit)

        seatOnPhotodiode(fit, showing: filter, in: content)
    }

    /// Sizes and seats the filter's whole frame on the die in the middle of the
    /// photodiode's package, which is the face it covers. Fitting the frame
    /// rather than the filter leaves everything authored inside it untouched,
    /// so the pop-up timeline still plays as drawn — just from where the die
    /// is and at the size it is.
    private static func seatOnPhotodiode(_ fit: Entity, showing filter: Entity, in content: Entity) {
        guard let photodiode = content.descendant(with: AssembledPartComponent.self, matching: {
            $0.kind == .photodiode
        }) else { return }

        let die = photodiode.findEntity(named: MartianScene.photodiodeDie) ?? photodiode
        let target = die.visualBounds(relativeTo: content)
        let spread = max(target.extents.x, target.extents.z) * BoardConfig.bayerFilterCoverage
        var bounds = filter.visualBounds(relativeTo: content)
        let width = max(bounds.extents.x, bounds.extents.z)
        guard width > 0, spread > 0 else { return }

        fit.scale *= spread / width

        bounds = filter.visualBounds(relativeTo: content)
        let seated = SIMD3<Float>(
            target.center.x,
            target.max.y + bounds.extents.y / 2 + target.extents.y * BoardConfig.bayerFilterLift,
            target.center.z
        )
        fit.position += seated - bounds.center
    }

    // Strips everything the entity doesn't hang off, leaving its ancestry whole.
    private static func prune(_ root: Entity, toChainReaching entity: Entity) {
        var kept = entity
        while let parent = kept.parent {
            for child in Array(parent.children) where child !== kept {
                child.removeFromParent()
            }
            if parent === root { return }
            kept = parent
        }
    }

    /// Lifts the photodiode and its filter off the board together and pops the
    /// filter up the way the scene's own `BayerFilter` timeline does, so the
    /// two read as the one core they make. They stay up until they are settled.
    static func floatSensorCore(in assembly: Entity) {
        guard let fit = assembly.descendant(with: BayerFilterComponent.self, matching: { _ in true }),
              let resting = fit.components[BayerFilterComponent.self]?.resting,
              let filter = fit.findEntity(named: MartianScene.bayerFilterGroup)
        else { return }

        filter.transform = resting
        for piece in [fit, photodiode(in: assembly)].compactMap({ $0 }) {
            lift(piece, by: floatOffset(for: piece), duration: BoardConfig.sensorCoreFloatDuration)
        }

        _ = try? StepTimelineFactory.playTimeline(named: MartianScene.bayerFilterTimeline, on: fit)
    }

    /// Brings the pair back down by the same lift and lays the filter back onto
    /// the photodiode where it belongs.
    static func settleSensorCore(in assembly: Entity) {
        guard let fit = assembly.descendant(with: BayerFilterComponent.self, matching: { _ in true })
        else { return }

        // First, and before anything is moved: the timeline keeps driving the
        // transforms it animates, holding its end pose after it plays out, so
        // the filter can only be moved back once it has stopped. Stopping it
        // afterwards would cancel the settling moves instead — `move(to:)` is
        // an animation on the same entities.
        StepTimelineFactory.stopAllTimelines(in: fit)

        for piece in [fit, photodiode(in: assembly)].compactMap({ $0 }) {
            lift(piece, by: -floatOffset(for: piece), duration: BoardConfig.bayerSettleDuration)
        }

        guard let resting = fit.components[BayerFilterComponent.self]?.resting,
              let filter = fit.findEntity(named: MartianScene.bayerFilterGroup)
        else { return }

        filter.move(
            to: resting,
            relativeTo: filter.parent,
            duration: BoardConfig.bayerSettleDuration,
            timingFunction: .easeInOut
        )
    }

    private static func photodiode(in assembly: Entity) -> Entity? {
        assembly.descendant(with: AssembledPartComponent.self, matching: { $0.kind == .photodiode })
    }

    // The pieces sit inside the sensor's own normalising scale, so the lift is
    // divided back out of it to stay the height in metres it is written as.
    private static func floatOffset(for piece: Entity) -> Float {
        let contentScale = max(piece.parent?.scale.y ?? 1, .ulpOfOne)
        return BoardConfig.sensorCoreFloatHeight / contentScale
    }

    private static func lift(_ piece: Entity, by offset: Float, duration: TimeInterval) {
        var target = piece.transform
        target.translation.y += offset
        piece.move(to: target, relativeTo: piece.parent, duration: duration, timingFunction: .easeInOut)
    }
}
