//
//  RGBWaveEntity.swift
//  Martian
//

import RealityKit
import Foundation

enum RGBWaveFactory {
    static var step3GroupName = "Step3Components"
    static var groupName = "RGBWave"
    static var waveNames = ["BlueWave", "GreenWave", "RedWave", "WhiteWave"]

    static var alignToSensorAxis = true

    static var centerOffset = SIMD3<Float>(0, -0.015, 0)

    static var forceSquare = true

    static var squareSide: Float?

    static var spreadScale: Float = 0.6

    static var waveScale: Float = 1

    static var perWaveOffset: [String: SIMD3<Float>] = [:]

    static var channels: [String: BayerCellFilter] = [
        "RedWave": .red,
        "GreenWave": .green,
        "BlueWave": .blue,
        "WhiteWave": .clear
    ]

    static var scaleByChannel = true

    static var normaliseToPeak = false

    static var minChannelScale: Float = 0.2

    static var maxChannelScale: Float = 1

    static var amplitudeOnly = true

    static var revealAfterFirstBarCycle = true

    static var loopWithBarCycle = true

    static var revealDelay: TimeInterval?

    static var visibleWindow: TimeInterval?

    static var resolvedRevealDelay: TimeInterval {
        revealDelay ?? (BayerFilterStepFactory.barStartDelay
                        + BayerFilterStepFactory.incomingDuration
                        + BayerFilterStepFactory.throughDuration)
    }

    static var resolvedVisibleWindow: TimeInterval {
        visibleWindow ?? BayerFilterStepFactory.holdDuration
    }

    static var animateReveal = true

    static var emergeStartScale: Float = 0.05

    static var emergeDuration: TimeInterval = 1.2

    static var emergeStagger: TimeInterval = 0.12

    static var emergeLateral = false

    private static var revealGeneration = 0

    static func cancelReveal() {
        revealGeneration += 1
    }

    private static func scheduleReveal(_ targets: [(entity: Entity, transform: Transform)],
                                        origin: SIMD3<Float>?,
                                        in step3: Entity) {
        revealGeneration += 1
        let token = revealGeneration

        guard revealAfterFirstBarCycle else {
            for target in targets { target.entity.isEnabled = true }
            return
        }

        for target in targets { target.entity.isEnabled = false }

        let delay = resolvedRevealDelay
        scheduleCycle(after: delay, token: token, targets, origin: origin, in: step3)

        if logPlacement {
            let window = resolvedVisibleWindow
            print("""
            RGBWave reveal:
              first at \(delay)s, then every \(BayerFilterStepFactory.cycleDuration)s
              visible \(window)s, emerge \(emergeDuration)s\(emergeDuration > window ? "  (LEBIH PANJANG DARI WINDOW)" : "")
              loop \(loopWithBarCycle), lateral \(emergeLateral)
            """)
        }
    }

    private static func scheduleCycle(after delay: TimeInterval,
                                       token: Int,
                                       _ targets: [(entity: Entity, transform: Transform)],
                                       origin: SIMD3<Float>?,
                                       in step3: Entity) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard token == revealGeneration else { return }

            for (index, target) in targets.enumerated() {
                let stagger = animateReveal ? emergeStagger * Double(index) : 0
                DispatchQueue.main.asyncAfter(deadline: .now() + stagger) {
                    guard token == revealGeneration else { return }
                    emerge(target, origin: origin, in: step3)
                }
            }

            guard loopWithBarCycle else { return }

            DispatchQueue.main.asyncAfter(deadline: .now() + resolvedVisibleWindow) {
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

    private static func emerge(_ target: (entity: Entity, transform: Transform),
                                origin: SIMD3<Float>?,
                                in step3: Entity) {
        guard animateReveal,
              let origin,
              let parent = target.entity.parent else {
            target.entity.isEnabled = true
            return
        }

        var start = target.transform
        start.scale = target.transform.scale * emergeStartScale

        let source = parent.convert(position: origin, from: step3)
        start.translation = emergeLateral
            ? source
            : SIMD3(target.transform.translation.x,
                    source.y,
                    target.transform.translation.z)

        target.entity.transform = start
        target.entity.isEnabled = true
        target.entity.move(to: target.transform,
                            relativeTo: parent,
                            duration: emergeDuration,
                            timingFunction: .easeOut)
    }

    static func channelShare(for channel: BayerCellFilter, reading: RGBReading) -> Float {
        let r = Float(reading.r), g = Float(reading.g), b = Float(reading.b)

        let value: Float
        switch channel {
        case .red: value = r
        case .green: value = g
        case .blue: value = b
        case .clear: value = (r + g + b) / 3
        }

        let peak = max(max(r, g), b)
        let divisor = (normaliseToPeak && peak > 0) ? peak : 255
        return min(max(value / divisor, 0), 1)
    }

    static func channelFactor(for name: String, reading: RGBReading?) -> Float {
        guard scaleByChannel, let reading, let channel = channels[name] else { return 1 }
        let share = channelShare(for: channel, reading: reading)
        return minChannelScale + (maxChannelScale - minChannelScale) * share
    }

    static var logPlacement = true

    private struct Authored {
        let positions: [String: SIMD3<Float>]
        let scales: [String: SIMD3<Float>]
        let centroid: SIMD3<Float>
        let squareHalf: Float
    }

    private static var authored: Authored?

    static func clearAuthored() {
        authored = nil
    }

    static func apply(in scene: Entity, reading: RGBReading? = nil) {
        guard let step3 = findDescendant(named: step3GroupName, in: scene),
              let group = findDescendant(named: groupName, in: step3) else { return }

        let waves = waveNames.compactMap { name in
            findDescendant(named: name, in: group).map { (name: name, entity: $0) }
        }
        guard !waves.isEmpty else {
            if logPlacement { print("RGBWave: no waves found under \(groupName)") }
            return
        }

        let state = authored ?? capture(waves, in: step3)
        authored = state

        var centre = state.centroid
        if alignToSensorAxis {
            centre.x = 0
            centre.z = 0
        }
        centre += centerOffset

        let half = ((squareSide.map { $0 / 2 } ?? state.squareHalf)) * spreadScale

        var factors: [String: Float] = [:]
        var targets: [(entity: Entity, transform: Transform)] = []

        for wave in waves {
            guard let basePosition = state.positions[wave.name],
                  let baseScale = state.scales[wave.name] else { continue }

            var spread = (basePosition - state.centroid) * spreadScale
            if forceSquare {
                spread.x = spread.x < 0 ? -half : half
                spread.z = spread.z < 0 ? -half : half
            }

            let extra = perWaveOffset[wave.name] ?? .zero
            let factor = channelFactor(for: wave.name, reading: reading)
            factors[wave.name] = factor

            var scale = baseScale * waveScale
            if amplitudeOnly {
                scale.y *= factor
            } else {
                scale *= factor
            }

            wave.entity.setPosition(centre + spread + extra, relativeTo: step3)
            wave.entity.transform.scale = scale

            targets.append((wave.entity, wave.entity.transform))
        }

        scheduleReveal(targets,
                        origin: BayerFilterStepFactory.photodiodeRestPosition,
                        in: step3)

        if logPlacement {
            print("""
            RGBWave placement:
              authored centre \(state.centroid)
              applied centre  \(centre)
              square \(forceSquare), side \(half * 2)
              spread \(spreadScale), wave \(waveScale), amplitudeOnly \(amplitudeOnly)
              reading \(reading.map { "\($0.r), \($0.g), \($0.b)" } ?? "none")
              channel factors \(factors.sorted { $0.key < $1.key }.map { "\($0.key) \(String(format: "%.2f", $0.value))" }.joined(separator: "  "))
            """)
        }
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

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
