//
//  Step4StepEntity.swift
//  Martian
//

import RealityKit
import Foundation

enum Step4StageFactory {
    static var groupName = "Step4Components"

    static var targetHeight: Float? = 0.03

    static var groupScale: Float = 1

    static var centreOnTarget = true

    static var centrePosition = SIMD3<Float>(0, 0.02, 0)

    static var positionOffset = SIMD3<Float>.zero

    static var rotationDegrees: SIMD3<Float>? = SIMD3<Float>(180, 0, 0)

    static var removeAssetLights = true

    static var logPlacement = true

    static var waveChannels: [String: BayerCellFilter] = [
        "RedWave": .red,
        "GreenWave": .green,
        "BlueWave": .blue,
        "WhiteWave": .clear
    ]

    static var squareChannels: [String: BayerCellFilter] = [
        "Square_Red": .red,
        "Square_Green": .green,
        "Square_Blue": .blue,
        "Square_White": .clear
    ]

    static var scaleWavesByChannel = true

    static var tileSquaresByChannel = true

    static var minTiles = 1

    static var maxTiles = 4

    static var meshLength: Float = 17

    static var tileSpacing: Float = 16.236

    static var squareWaveNodeName = "SquareWave"

    static var wallName = "ColorToFreqConvert"

    static var clampWavesToWall = true

    static var anchorSquaresToWall = true

    static var wallGap: Float = 0.002

    static var squareOvershootFraction: Float = 0.8

    static var wavesNeedingAnimation: Set<String> = ["BlueWave"]

    private static var authored: Transform?

    private static var squareBaseScales: [String: SIMD3<Float>] = [:]

    private static var squareBasePositions: [String: SIMD3<Float>] = [:]

    private static var waveBaseScales: [String: SIMD3<Float>] = [:]

    private static var waveBasePositions: [String: SIMD3<Float>] = [:]

    private static var tiles: [Entity] = []

    static func clearAuthored() {
        authored = nil
        squareBaseScales.removeAll()
        squareBasePositions.removeAll()
        waveBaseScales.removeAll()
        waveBasePositions.removeAll()
        removeTiles()
    }

    static func removeTiles() {
        for tile in tiles { tile.removeFromParent() }
        tiles.removeAll()
    }

    static func tileCount(for share: Float) -> Int {
        let response = pow(min(max(share, 0), 1), 2.2)
        let span = Float(maxTiles - minTiles)
        return max(1, Int((Float(minTiles) + span * response).rounded()))
    }

    static func apply(in scene: Entity, reading: RGBReading? = nil) {
        guard let group = findDescendant(named: groupName, in: scene),
              let parent = group.parent else { return }

        applyDynamics(in: group, reading: reading)

        if removeAssetLights {
            stripLights(from: group)
        }

        let base = authored ?? group.transform
        authored = base
        group.transform = base

        if let degrees = rotationDegrees {
            let radians = degrees * (.pi / 180)
            group.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                              * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                              * simd_quatf(angle: radians.z, axis: [0, 0, 1])
        }

        let raw = group.visualBounds(relativeTo: parent)
        guard raw.extents.y > 0 else { return }

        let scale = targetHeight.map { $0 / raw.extents.y } ?? groupScale
        group.transform.scale = base.scale * scale

        if centreOnTarget {
            let scaled = group.visualBounds(relativeTo: parent)
            group.position += (centrePosition - scaled.center) + positionOffset
        } else {
            group.position += positionOffset
        }

        if logPlacement {
            let final = group.visualBounds(relativeTo: parent)
            print("""
            Step4 placement:
              authored extents \(raw.extents)
              scale \(scale)
              final extents \(final.extents)
              final centre  \(final.center)
            """)
        }
    }

    private static func applyDynamics(in group: Entity, reading: RGBReading?) {
        removeTiles()
        guard let reading else { return }

        let wall = findDescendant(named: wallName, in: group)?.visualBounds(relativeTo: group)

        if scaleWavesByChannel {
            for (name, channel) in waveChannels {
                guard let wave = findDescendant(named: name, in: group) else { continue }

                let base = waveBaseScales[name] ?? wave.transform.scale
                waveBaseScales[name] = base
                let basePosition = waveBasePositions[name] ?? wave.position
                waveBasePositions[name] = basePosition

                wave.transform.scale = base
                wave.position = basePosition

                let share = RGBWaveFactory.channelShare(for: channel, reading: reading)
                let factor = RGBWaveFactory.minChannelScale
                    + (RGBWaveFactory.maxChannelScale - RGBWaveFactory.minChannelScale) * share

                var scale = base
                scale.y *= factor
                wave.transform.scale = scale

                guard clampWavesToWall, let wall else { continue }

                let before = wave.visualBounds(relativeTo: group)
                let length = before.max.y - before.min.y
                let wanted = before.max.y - (wall.max.y + wallGap)
                guard length > 0, wanted > 0 else { continue }

                scale.x = base.x * (wanted / length)
                wave.transform.scale = scale

                let after = wave.visualBounds(relativeTo: group)
                wave.position.y += before.max.y - after.max.y
            }
        }

        guard tileSquaresByChannel else { return }

        var counts: [String: Int] = [:]

        for (name, channel) in squareChannels {
            guard let square = findDescendant(named: name, in: group) else { continue }

            let base = squareBaseScales[name] ?? square.transform.scale
            squareBaseScales[name] = base
            let basePosition = squareBasePositions[name] ?? square.position
            squareBasePositions[name] = basePosition

            square.transform.scale = base
            square.position = basePosition

            let share = RGBWaveFactory.channelShare(for: channel, reading: reading)
            let count = tileCount(for: share)
            counts[name] = count

            let span = meshLength + Float(count - 1) * tileSpacing
            var scale = base
            scale.x = base.x * (meshLength / span)
            square.transform.scale = scale

            addTiles(count: count, to: square)

            guard anchorSquaresToWall, let wall else { continue }

            let bounds = square.visualBounds(relativeTo: group)
            let overshoot = squareOvershootFraction * (wall.max.y - wall.min.y)
            square.position.y += (wall.min.y - wallGap + overshoot) - bounds.max.y
        }

        if logPlacement {
            let summary = counts.sorted { $0.key < $1.key }
                .map { "\($0.key.replacingOccurrences(of: "Square_", with: "")) \($0.value * 8) siklus" }
                .joined(separator: "  ")
            print("Step4 square waves: \(summary)")
        }

        startMissingAnimations(in: group)
    }

    private static func startMissingAnimations(in group: Entity) {
        guard !wavesNeedingAnimation.isEmpty else { return }

        let hosts = wavesNeedingAnimation.compactMap { name -> Entity? in
            guard let wave = findDescendant(named: name, in: group) else { return nil }
            return animationHost(in: wave)
        }
        guard !hosts.isEmpty else { return }

        DispatchQueue.main.async {
            for host in hosts {
                guard let resource = host.availableAnimations.first else { continue }
                host.stopAllAnimations()
                host.playAnimation(resource.repeat(duration: .infinity))
            }
        }
    }

    private static func animationHost(in root: Entity) -> Entity? {
        if !root.availableAnimations.isEmpty { return root }
        for child in root.children {
            if let match = animationHost(in: child) { return match }
        }
        return nil
    }

    private static func addTiles(count: Int, to square: Entity) {
        guard count > 1,
              let node = findDescendant(named: squareWaveNodeName, in: square) else { return }

        let originals = Array(node.children)

        for index in 1..<count {
            for original in originals {
                let clone = original.clone(recursive: true)
                clone.name = "\(original.name)_tile\(index)"
                clone.position.x += tileSpacing * Float(index)
                node.addChild(clone)
                tiles.append(clone)
            }
        }
    }

    private static func stripLights(from entity: Entity) {
        entity.components.remove(PointLightComponent.self)
        entity.components.remove(SpotLightComponent.self)
        entity.components.remove(DirectionalLightComponent.self)
        entity.components.remove(ImageBasedLightComponent.self)
        entity.components.remove(ImageBasedLightReceiverComponent.self)
        for child in entity.children { stripLights(from: child) }
    }

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
