//
//  BayerStepAnimator.swift
//  Martian
//

import RealityKit
import Foundation

final class BayerStepAnimator {
    private var generation = 0
    private var entities: BayerFilterStepEntities?

    private var baseTransforms: [Entity.ID: Transform] = [:]

    private var baseHalfHeights: [Entity.ID: Float] = [:]

    var isRunning: Bool { entities != nil }

    func start(_ entities: BayerFilterStepEntities, after delay: TimeInterval = 0) {
        stop()

        self.entities = entities
        generation += 1
        let token = generation

        BayerFilterStepFactory.applyBarScaleMatch(to: entities.cells)
        BayerFilterStepFactory.applyThroughBarLengths(to: entities.cells)
        BayerFilterStepFactory.applyBarGrid(to: entities)

        baseTransforms.removeAll()
        baseHalfHeights.removeAll()
        for cell in entities.cells {
            baseTransforms[cell.incoming.id] = cell.incoming.transform
            baseTransforms[cell.through.id] = cell.through.transform
            baseHalfHeights[cell.incoming.id] = cell.incoming.visualBounds(relativeTo: cell.incoming.parent).extents.y / 2
            baseHalfHeights[cell.through.id] = cell.through.visualBounds(relativeTo: cell.through.parent).extents.y / 2
        }

        guard delay > 0 else {
            runCycle(token)
            return
        }

        for cell in entities.cells {
            cell.incoming.isEnabled = false
            cell.through.isEnabled = false
        }

        schedule(after: delay, token: token) { [weak self] in
            self?.runCycle(token)
        }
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

    private func runCycle(_ token: Int) {
        guard token == generation, let entities else { return }

        reset(entities)

        for cell in entities.cells {
            move(cell.incoming, byY: -entities.incomingTravel,
                 duration: BayerFilterStepFactory.incomingDuration)
        }

        schedule(after: BayerFilterStepFactory.incomingDuration, token: token) { [weak self] in
            guard let self, let entities = self.entities else { return }

            for cell in entities.cells {
                if cell.passesLight {
                    self.placeAtHandoff(cell, travel: entities.incomingTravel)
                    cell.incoming.isEnabled = false
                    cell.through.isEnabled = true
                    self.move(cell.through, byY: -entities.throughTravel * cell.lengthFactor,
                              duration: BayerFilterStepFactory.throughDuration)
                } else {
                    self.squash(cell.incoming, travel: entities.incomingTravel,
                                duration: BayerFilterStepFactory.throughDuration)
                }
            }
        }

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

    private func placeAtHandoff(_ cell: BayerCell, travel: Float) {
        guard let incomingBase = baseTransforms[cell.incoming.id],
              let throughBase = baseTransforms[cell.through.id] else { return }

        var handoff = throughBase
        handoff.translation = incomingBase.translation
        handoff.translation.y -= travel

        if let incomingHalf = baseHalfHeights[cell.incoming.id],
           let throughHalf = baseHalfHeights[cell.through.id] {
            handoff.translation.y -= (incomingHalf - throughHalf)
        }

        cell.through.transform = handoff
    }

    private func squash(_ entity: Entity, travel: Float, duration: TimeInterval) {
        guard let base = baseTransforms[entity.id] else { return }

        let factor = max(BayerFilterStepFactory.blockedSquashFactor,
                         BayerFilterStepFactory.minimumSquashScale)

        var target = base
        target.translation.y -= travel
        target.scale.y = base.scale.y * factor

        if let halfHeight = baseHalfHeights[entity.id] {
            target.translation.y -= halfHeight * (1 - factor)
        }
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
