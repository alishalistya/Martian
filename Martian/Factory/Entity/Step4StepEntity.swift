//
//  Step4StepEntity.swift
//  Martian
//

import RealityKit
import Foundation

/// Builds step 4 of the explainer: the square-wave output the sensor converts colour into.
enum Step4StageFactory {
    private static let groupName = "Step4Components"

    private static let targetHeight: Float = 0.03
    private static let centrePosition = SIMD3<Float>(0, 0.025, 0)
    private static let rotationDegrees = SIMD3<Float>(180, 0, 0)

    private static let waveChannels: [String: BayerCellFilter] = [
        "RedWave": .red,
        "GreenWave": .green,
        "BlueWave": .blue,
        "WhiteWave": .clear
    ]

    private static let squareChannels: [String: BayerCellFilter] = [
        "Square_Red": .red,
        "Square_Green": .green,
        "Square_Blue": .blue,
        "Square_White": .clear
    ]

    private static let minTiles = 1
    private static let maxTiles = 4
    private static let meshLength: Float = 17
    private static let tileSpacing: Float = 16.236

    private static let squareWaveNodeName = "SquareWave"
    private static let wallName = "ColorToFreqConvert"
    private static let wallGap: Float = 0.002
    private static let squareOvershootFraction: Float = 0.8

    private static let wavesNeedingAnimation: Set<String> = ["BlueWave"]

    private static let photodiodeSourceGroup = "Step3Components"
    private static let photodiodeName = "Comp___Photodiode"
    private static let photodiodeHeightFraction: Float = 0.3
    private static let bayerFilterName = "bayer_filter"

    private static var bayerFilter: Entity?
    private static var photodiode: Entity?
    private static var authored: Transform?

    private static var squareBaseScales: [String: SIMD3<Float>] = [:]
    private static var squareBasePositions: [String: SIMD3<Float>] = [:]
    private static var waveBaseScales: [String: SIMD3<Float>] = [:]
    private static var waveBasePositions: [String: SIMD3<Float>] = [:]

    private static var tiles: [Entity] = []

    private static func removeTiles() {
        for tile in tiles { tile.removeFromParent() }
        tiles.removeAll()
    }

    /// How many wave cycles a channel's share of the reading is worth.
    private static func tileCount(for share: Float) -> Int {
        let response = pow(min(max(share, 0), 1), 2.2)
        let span = Float(maxTiles - minTiles)
        return max(1, Int((Float(minTiles) + span * response).rounded()))
    }

    /// Shows step 4 for the locked reading.
    static func apply(in scene: Entity, reading: RGBReading? = nil) {
        guard let group = scene.descendant(named: groupName),
              let parent = group.parent else { return }

        applyDynamics(in: group, reading: reading)
        applyPhotodiode(in: scene, group: group)
        stripLights(from: group)
        fitGroup(group, in: parent)
    }

    /// Bounds of everything in the group but the photodiode, which is fitted separately.
    private static func contentBounds(of group: Entity, relativeTo reference: Entity) -> BoundingBox? {
        var result: BoundingBox?
        for child in group.children where child !== photodiodeHolder {
            let bounds = child.visualBounds(relativeTo: reference)
            guard bounds.extents.x > 0 || bounds.extents.y > 0 || bounds.extents.z > 0 else { continue }
            result = result.map { $0.union(bounds) } ?? bounds
        }
        return result
    }

    /// Sizes the group to `targetHeight` and centres its waves over the sensor.
    private static func fitGroup(_ group: Entity, in parent: Entity) {
        let base = authored ?? group.transform
        authored = base
        group.transform = base

        let radians = rotationDegrees * (.pi / 180)
        group.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                          * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                          * simd_quatf(angle: radians.z, axis: [0, 0, 1])

        guard let raw = contentBounds(of: group, relativeTo: parent), raw.extents.y > 0 else { return }

        group.transform.scale = base.scale * (targetHeight / raw.extents.y)

        guard let scaled = contentBounds(of: group, relativeTo: parent) else { return }

        var reference = scaled.center
        if let waveCentre = waveClusterCentre(in: group, relativeTo: parent) {
            reference.x = waveCentre.x
            reference.z = waveCentre.z
        }
        group.position += centrePosition - reference
    }

    private static func waveClusterCentre(in group: Entity, relativeTo reference: Entity) -> SIMD3<Float>? {
        var sum = SIMD3<Float>.zero
        var count: Float = 0

        for name in waveChannels.keys {
            guard let wave = group.descendant(named: name) else { continue }
            sum += wave.position(relativeTo: reference)
            count += 1
        }

        guard count > 0 else { return nil }
        return sum / count
    }

    /// Scales each wave by its channel and tiles its square wave, both against the reading.
    private static func applyDynamics(in group: Entity, reading: RGBReading?) {
        removeTiles()
        guard let reading else { return }

        let wall = group.descendant(named: wallName)?.visualBounds(relativeTo: group)

        for (name, channel) in waveChannels {
            guard let wave = group.descendant(named: name) else { continue }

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

            guard let wall else { continue }

            let before = wave.visualBounds(relativeTo: group)
            let length = before.max.y - before.min.y
            let wanted = before.max.y - (wall.max.y + wallGap)
            guard length > 0, wanted > 0 else { continue }

            scale.x = base.x * (wanted / length)
            wave.transform.scale = scale

            let after = wave.visualBounds(relativeTo: group)
            wave.position.y += before.max.y - after.max.y
        }

        for (name, channel) in squareChannels {
            guard let square = group.descendant(named: name) else { continue }

            let base = squareBaseScales[name] ?? square.transform.scale
            squareBaseScales[name] = base
            let basePosition = squareBasePositions[name] ?? square.position
            squareBasePositions[name] = basePosition

            square.transform.scale = base
            square.position = basePosition

            let share = RGBWaveFactory.channelShare(for: channel, reading: reading)
            let count = tileCount(for: share)

            let span = meshLength + Float(count - 1) * tileSpacing
            var scale = base
            scale.x = base.x * (meshLength / span)
            square.transform.scale = scale

            addTiles(count: count, to: square)

            guard let wall else { continue }

            let bounds = square.visualBounds(relativeTo: group)
            let overshoot = squareOvershootFraction * (wall.max.y - wall.min.y)
            square.position.y += (wall.min.y - wallGap + overshoot) - bounds.max.y
        }

        startMissingAnimations(in: group)
    }

    private static var photodiodeHolder: Entity?
    private static var photodiodeGeneration = 0

    /// Drops the pending photodiode placement when the step is left.
    static func cancelPhotodiode() {
        photodiodeGeneration += 1
    }

    /// Clones step 3's photodiode and filter into this step, then places them once the waves are sized.
    private static func applyPhotodiode(in scene: Entity, group: Entity) {
        if photodiodeHolder?.parent == nil {
            guard let source = scene.descendant(named: photodiodeSourceGroup)
                .flatMap({ $0.descendant(named: photodiodeName) }) else { return }

            let holder = Entity()
            holder.name = "\(photodiodeName)_step4"
            group.addChild(holder)

            let clone = source.clone(recursive: true)
            clone.transform = Transform(
                scale: BayerFilterStepFactory.photodiodeRestScale ?? source.transform.scale,
                rotation: source.orientation,
                translation: BayerFilterStepFactory.photodiodeRestPosition ?? source.position)
            holder.addChild(clone)

            photodiodeHolder = holder
            photodiode = clone

            if let filterSource = scene.descendant(named: photodiodeSourceGroup)
                .flatMap({ $0.descendant(named: bayerFilterName) }) {
                let filterClone = filterSource.clone(recursive: true)
                filterClone.name = bayerFilterName + "_step4"
                filterClone.transform = Transform(
                    scale: SIMD3(repeating: BayerFilterStepFactory.filterRestScale),
                    rotation: filterSource.orientation,
                    translation: BayerFilterStepFactory.filterRestPosition)
                holder.addChild(filterClone)
                bayerFilter = filterClone
            }
        }

        guard let holder = photodiodeHolder else { return }
        holder.isEnabled = false

        photodiodeGeneration += 1
        let token = photodiodeGeneration

        DispatchQueue.main.async {
            guard token == photodiodeGeneration else { return }
            if let parent = group.parent {
                fitGroup(group, in: parent)
            }
            placePhotodiode(holder, in: group)
        }
    }

    /// Sits the photodiode above the waves, matching the height it had in step 3 where possible.
    private static func placePhotodiode(_ holder: Entity, in group: Entity) {
        var waveBounds: BoundingBox?
        for name in waveChannels.keys {
            guard let wave = group.descendant(named: name) else { continue }
            let bounds = wave.visualBounds(relativeTo: group)
            guard bounds.extents.y > 0 else { continue }
            waveBounds = waveBounds.map { $0.union(bounds) } ?? bounds
        }

        guard let waves = waveBounds, waves.extents.y > 0 else { return }

        holder.isEnabled = true
        holder.transform = .identity

        let gauge = photodiode ?? holder
        var measured = gauge.visualBounds(relativeTo: group)
        guard measured.extents.y > 0 else { return }

        var matched = false

        if let step3Height = BayerFilterStepFactory.photodiodeRestExtents?.y,
           let reference = group.parent,
           step3Height > 0 {
            let here = gauge.visualBounds(relativeTo: reference).extents.y
            if here > 0 {
                holder.transform.scale = SIMD3(repeating: step3Height / here)
                measured = gauge.visualBounds(relativeTo: group)
                matched = true
            }
        }

        if !matched {
            let wanted = waves.extents.y * photodiodeHeightFraction
            if wanted > 0 {
                holder.transform.scale = SIMD3(repeating: wanted / measured.extents.y)
                measured = gauge.visualBounds(relativeTo: group)
            }
        }

        let target = waves.max.y + measured.extents.y / 2
        holder.position += SIMD3(waves.center.x - measured.center.x,
                                  target - measured.center.y,
                                  waves.center.z - measured.center.z)

        if let filter = bayerFilter {
            filter.isEnabled = true
            filter.position = BayerFilterStepFactory.filterRestPosition
        }
    }

    /// Starts the authored loops on the waves whose animation does not play by itself.
    private static func startMissingAnimations(in group: Entity) {
        guard !wavesNeedingAnimation.isEmpty else { return }

        let hosts = wavesNeedingAnimation.compactMap { name -> Entity? in
            guard let wave = group.descendant(named: name) else { return nil }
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

    /// Repeats a square wave's mesh along X so a brighter channel reads as more cycles.
    private static func addTiles(count: Int, to square: Entity) {
        guard count > 1,
              let node = square.descendant(named: squareWaveNodeName) else { return }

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

    /// Blender lights ride along in the asset and blow out the AR scene.
    private static func stripLights(from entity: Entity) {
        entity.components.remove(PointLightComponent.self)
        entity.components.remove(SpotLightComponent.self)
        entity.components.remove(DirectionalLightComponent.self)
        entity.components.remove(ImageBasedLightComponent.self)
        entity.components.remove(ImageBasedLightReceiverComponent.self)
        for child in entity.children { stripLights(from: child) }
    }
}
