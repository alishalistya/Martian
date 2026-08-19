//
//  RGBWaveEntity.swift
//  Martian
//

import RealityKit
import Foundation

/// Places and reveals the four channel waves that rise out of the photodiode in step 3.
enum RGBWaveFactory {
    private static let step3GroupName = "Step3Components"
    private static let groupName = "RGBWave"
    private static let waveNames = ["BlueWave", "GreenWave", "RedWave", "WhiteWave"]

    private static let centerOffset = SIMD3<Float>(0, -0.025, 0)
    private static let spreadScale: Float = 0.6

    private static let channels: [String: BayerCellFilter] = [
        "RedWave": .red,
        "GreenWave": .green,
        "BlueWave": .blue,
        "WhiteWave": .clear
    ]

    static let minChannelScale: Float = 0.2
    static let maxChannelScale: Float = 1

    /// The waves come up once the first bar cycle has reached the photodiode, and last as long as its hold.
    private static var revealDelay: TimeInterval {
        BayerFilterStepFactory.barStartDelay
            + BayerFilterStepFactory.incomingDuration
            + BayerFilterStepFactory.throughDuration
    }

    private static var visibleWindow: TimeInterval { BayerFilterStepFactory.holdDuration }

    private static let emergeStartScale: Float = 0.05
    private static let emergeDuration: TimeInterval = 1.2
    private static let emergeStagger: TimeInterval = 0.12

    private static var revealGeneration = 0

    /// Drops the pending reveal cycles when the step is left.
    static func cancelReveal() {
        revealGeneration += 1
    }

    private static func scheduleReveal(_ targets: [(entity: Entity, transform: Transform)],
                                        origin: SIMD3<Float>?,
                                        in step3: Entity) {
        revealGeneration += 1
        let token = revealGeneration

        for target in targets { target.entity.isEnabled = false }

        scheduleCycle(after: revealDelay, token: token, targets, origin: origin, in: step3)
    }

    /// One reveal, hidden again after the hold, then rescheduled in step with the bar cycle.
    private static func scheduleCycle(after delay: TimeInterval,
                                       token: Int,
                                       _ targets: [(entity: Entity, transform: Transform)],
                                       origin: SIMD3<Float>?,
                                       in step3: Entity) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard token == revealGeneration else { return }

            for (index, target) in targets.enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + emergeStagger * Double(index)) {
                    guard token == revealGeneration else { return }
                    emerge(target, origin: origin, in: step3)
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + visibleWindow) {
                guard token == revealGeneration else { return }
                for target in targets {
                    target.entity.stopAllAnimations()
                    target.entity.transform = target.transform
                    target.entity.isEnabled = false
                }
            }

            scheduleCycle(after: BayerFilterStepFactory.cycleDuration,
                           token: token,
                           targets,
                           origin: origin,
                           in: step3)
        }
    }

    /// Grows a wave out of the photodiode into its placed pose.
    private static func emerge(_ target: (entity: Entity, transform: Transform),
                                origin: SIMD3<Float>?,
                                in step3: Entity) {
        guard let origin,
              let parent = target.entity.parent else {
            target.entity.isEnabled = true
            return
        }

        var start = target.transform
        start.scale = target.transform.scale * emergeStartScale

        let source = parent.convert(position: origin, from: step3)
        start.translation = SIMD3(target.transform.translation.x,
                                  source.y,
                                  target.transform.translation.z)

        target.entity.transform = start
        target.entity.isEnabled = true
        target.entity.move(to: target.transform,
                            relativeTo: parent,
                            duration: emergeDuration,
                            timingFunction: .easeOut)
    }

    /// How much of the reading a channel accounts for, 0...1.
    static func channelShare(for channel: BayerCellFilter, reading: RGBReading) -> Float {
        let r = Float(reading.r), g = Float(reading.g), b = Float(reading.b)

        let value: Float
        switch channel {
        case .red: value = r
        case .green: value = g
        case .blue: value = b
        case .clear: value = (r + g + b) / 3
        }

        return min(max(value / 255, 0), 1)
    }

    /// The amplitude a named wave gets from the reading.
    static func channelFactor(for name: String, reading: RGBReading?) -> Float {
        guard let reading, let channel = channels[name] else { return 1 }
        let share = channelShare(for: channel, reading: reading)
        return minChannelScale + (maxChannelScale - minChannelScale) * share
    }

    /// The authored layout, captured once so repeated applies do not compound.
    private struct Authored {
        let positions: [String: SIMD3<Float>]
        let scales: [String: SIMD3<Float>]
        let centroid: SIMD3<Float>
        let squareHalf: Float
    }

    private static var authored: Authored?

    /// Squares the four waves up over the sensor, scales each by its channel and starts the reveal.
    static func apply(in scene: Entity, reading: RGBReading? = nil) {
        guard let step3 = scene.descendant(named: step3GroupName),
              let group = step3.descendant(named: groupName) else { return }

        let waves = waveNames.compactMap { name in
            group.descendant(named: name).map { (name: name, entity: $0) }
        }
        guard !waves.isEmpty else { return }

        let state = authored ?? capture(waves, in: step3)
        authored = state

        var centre = state.centroid
        centre.x = 0
        centre.z = 0
        centre += centerOffset

        let half = state.squareHalf * spreadScale

        var targets: [(entity: Entity, transform: Transform)] = []

        for wave in waves {
            guard let basePosition = state.positions[wave.name],
                  let baseScale = state.scales[wave.name] else { continue }

            var spread = (basePosition - state.centroid) * spreadScale
            spread.x = spread.x < 0 ? -half : half
            spread.z = spread.z < 0 ? -half : half

            var scale = baseScale
            scale.y *= channelFactor(for: wave.name, reading: reading)

            wave.entity.setPosition(centre + spread, relativeTo: step3)
            wave.entity.transform.scale = scale

            targets.append((wave.entity, wave.entity.transform))
        }

        scheduleReveal(targets,
                        origin: BayerFilterStepFactory.photodiodeRestPosition,
                        in: step3)
    }

    private static func capture(_ waves: [(name: String, entity: Entity)], in step3: Entity) -> Authored {
        var positions: [String: SIMD3<Float>] = [:]
        var scales: [String: SIMD3<Float>] = [:]
        var sum = SIMD3<Float>.zero

        for wave in waves {
            let position = wave.entity.position(relativeTo: step3)
            positions[wave.name] = position
            scales[wave.name] = wave.entity.transform.scale
            sum += position
        }

        let centroid = sum / Float(waves.count)
        let halfX = positions.values.map { abs($0.x - centroid.x) }.max() ?? 0
        let halfZ = positions.values.map { abs($0.z - centroid.z) }.max() ?? 0

        return Authored(positions: positions,
                         scales: scales,
                         centroid: centroid,
                         squareHalf: (halfX + halfZ) / 2)
    }
}
