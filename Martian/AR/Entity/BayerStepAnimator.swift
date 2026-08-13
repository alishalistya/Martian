//
//  BayerStepAnimator.swift
//  Martian
//

import RealityKit
import Foundation

/// Runs the Step 3 light-through-filter cycle over the 8x8 RGBW mosaic.
///
/// Written as an explicit cycle rather than a looping `FromToByAnimation` because the phases
/// target different sets of entities and must stay in step: a coloured bar may only start
/// descending once the white bar above it has actually reached the filter.
///
/// Main-thread by convention, matching the rest of the AR code — deliberately not
/// `@MainActor`, since `SensorPlacementCoordinator` is a plain nonisolated class and the
/// project builds in Swift 5 language mode.
final class BayerStepAnimator {

    private var generation = 0
    private var entities: BayerFilterStepEntities?

    /// Resting transforms captured at start, so every cycle replays from the same pose
    /// instead of drifting further down on each repeat.
    ///
    /// The whole `Transform` is stored, not just the position: the blocked-cell effect
    /// squashes `scale.y`, and that has to be restored to the value the asset actually
    /// carries rather than to an assumed default.
    private var baseTransforms: [Entity.ID: Transform] = [:]

    /// Half-height of each bar at rest, measured once while nothing is animating.
    ///
    /// Needed to squash a bar about its bottom face instead of its centre. Measured up front
    /// rather than at squash time because `visualBounds` on a mid-animation entity reports
    /// wherever the tween currently is.
    private var baseHalfHeights: [Entity.ID: Float] = [:]

    var isRunning: Bool { entities != nil }

    func start(_ entities: BayerFilterStepEntities) {
        stop()

        self.entities = entities
        generation += 1
        let token = generation

        // Re-apply before capturing - `restoreBaseline` reverts this on every step change.
        BayerFilterStepFactory.applyBarScaleMatch(to: entities.cells)

        baseTransforms.removeAll()
        baseHalfHeights.removeAll()
        for cell in entities.cells {
            baseTransforms[cell.incoming.id] = cell.incoming.transform
            baseTransforms[cell.through.id] = cell.through.transform
            baseHalfHeights[cell.incoming.id] = cell.incoming.visualBounds(relativeTo: cell.incoming.parent).extents.y / 2
        }

        runCycle(token)
    }

    func stop() {
        generation += 1

        if let entities {
            for cell in entities.cells {
                cell.incoming.stopAllAnimations()
                cell.through.stopAllAnimations()
            }
            reset(entities)
        }

        entities = nil
        baseTransforms.removeAll()
    }

    // MARK: - Cycle

    private func runCycle(_ token: Int) {
        guard token == generation, let entities else { return }

        reset(entities)

        // Phase 1: white light arrives at every cell of the mosaic.
        for cell in entities.cells {
            move(cell.incoming, byY: -entities.incomingTravel,
                 duration: BayerFilterStepFactory.incomingDuration)
        }

        // Phase 2: cells whose filter matches the light pass it on; the rest absorb it.
        schedule(after: BayerFilterStepFactory.incomingDuration, token: token) { [weak self] in
            guard let self, let entities = self.entities else { return }

            for cell in entities.cells {
                if cell.passesLight {
                    // Hand off at the filter plane: the coloured bar takes over from exactly
                    // where the white bar stopped, then carries on downward. Without this it
                    // would restart from its authored position and visibly jump back up.
                    self.placeAtHandoff(cell, travel: entities.incomingTravel)
                    cell.incoming.isEnabled = false
                    cell.through.isEnabled = true
                    self.move(cell.through, byY: -entities.throughTravel,
                              duration: BayerFilterStepFactory.throughDuration)
                } else {
                    // Absorbed: the light got as far as the filter and no further.
                    self.squash(cell.incoming, travel: entities.incomingTravel,
                                duration: BayerFilterStepFactory.throughDuration)
                }
            }
        }

        // Optionally clear the absorbed bars away once they've finished collapsing.
        if BayerFilterStepFactory.hideBlockedBarsAfterSquash {
            let squashEnd = BayerFilterStepFactory.incomingDuration + BayerFilterStepFactory.throughDuration
            schedule(after: squashEnd, token: token) { [weak self] in
                guard let entities = self?.entities else { return }
                for cell in entities.blockedCells {
                    cell.incoming.isEnabled = false
                }
            }
        }

        let total = BayerFilterStepFactory.incomingDuration
            + BayerFilterStepFactory.throughDuration
            + BayerFilterStepFactory.holdDuration

        schedule(after: total, token: token) { [weak self] in
            self?.runCycle(token)
        }
    }

    private func reset(_ entities: BayerFilterStepEntities) {
        for cell in entities.cells {
            if let base = baseTransforms[cell.incoming.id] {
                cell.incoming.transform = base
            }
            cell.incoming.isEnabled = true

            if let base = baseTransforms[cell.through.id] {
                cell.through.transform = base
            }
            cell.through.isEnabled = false
        }
    }

    private func move(_ entity: Entity, byY offset: Float, duration: TimeInterval) {
        var target = entity.transform
        target.translation.y += offset
        entity.move(to: target, relativeTo: entity.parent, duration: duration, timingFunction: .easeInOut)
    }

    /// Moves the coloured bar to where the white bar finished phase 1, keeping its own
    /// scale and rotation.
    ///
    /// Derived from the stored base transform rather than read off `cell.incoming` directly,
    /// because that bar has just been animated and reading its live transform mid-tween is
    /// exactly the trap that produced the shrinking-cone bug.
    private func placeAtHandoff(_ cell: BayerCell, travel: Float) {
        guard let incomingBase = baseTransforms[cell.incoming.id],
              let throughBase = baseTransforms[cell.through.id] else { return }

        var handoff = throughBase
        handoff.translation = incomingBase.translation
        handoff.translation.y -= travel
        cell.through.transform = handoff
    }

    /// Collapses a bar onto its own bottom face.
    ///
    /// Scaling alone pulls both ends toward the entity's origin, which for these cubes is
    /// their centre — so the bar would shrink away from the filter as well as toward it.
    /// Shifting the centre down by the height that was lost keeps the bottom face planted.
    private func squash(_ entity: Entity, travel: Float, duration: TimeInterval) {
        guard let base = baseTransforms[entity.id] else { return }

        // Clamped: animating a scale axis to 0 yields a singular transform, and the rotation
        // recovered from decomposing it is arbitrary - the bar spins as it flattens.
        let factor = max(BayerFilterStepFactory.blockedSquashFactor,
                         BayerFilterStepFactory.minimumSquashScale)

        // Built from the stored base rather than the live transform, which is still settling
        // from the phase 1 tween.
        var target = base
        target.translation.y -= travel
        target.scale.y = base.scale.y * factor

        if let halfHeight = baseHalfHeights[entity.id] {
            // Drop the centre by the height lost, so the bottom face stays on the filter.
            target.translation.y -= halfHeight * (1 - factor)
        }
        // Then lift fractionally clear of the surface so the two don't z-fight.
        target.translation.y += BayerFilterStepFactory.blockedSquashLift

        entity.move(to: target, relativeTo: entity.parent, duration: duration, timingFunction: .easeOut)
    }

    private func schedule(after delay: TimeInterval, token: Int, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, token == self.generation else { return }
            work()
        }
    }
}
