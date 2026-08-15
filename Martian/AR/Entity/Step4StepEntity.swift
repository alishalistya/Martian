//
//  Step4StepEntity.swift
//  Martian
//

import RealityKit
import Foundation

enum PhotodiodeSide {
    case beyondWaveTop
    case beyondWaveBottom
    case waveCentre
}

enum Step4StageFactory {
    static var groupName = "Step4Components"

    static var targetHeight: Float? = 0.03

    static var groupScale: Float = 1

    static var centreOnTarget = true

    static var centreOnWaves = true

    static var centrePosition = SIMD3<Float>(0, 0.025, 0)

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

    static var groupSignals = true

    static var signalScale: Float = 1

    static var signalOffset = SIMD3<Float>.zero

    static var clampWavesToWall = true

    static var anchorSquaresToWall = true

    static var wallGap: Float = 0.002

    static var squareOvershootFraction: Float = 0.8

    static var wavesNeedingAnimation: Set<String> = ["BlueWave"]

    static var showPhotodiode = true

    static var photodiodeSourceGroup = "Step3Components"

    static var photodiodeName = "Comp___Photodiode"

    static var photodiodeScale: Float = 1

    static var photodiodeMatchStep3 = true

    static var photodiodeHeightFraction: Float? = 0.3

    static var photodiodeSide: PhotodiodeSide = .beyondWaveTop

    static var photodiodeGap: Float = 0.0

    static var photodiodeOffset = SIMD3<Float>.zero

    static var showBayerFilter = true

    static var bayerFilterName = "bayer_filter"

    static var bayerFilterOffset = SIMD3<Float>.zero

    private static var bayerFilter: Entity?

    private static var photodiode: Entity?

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
        photodiodeHolder?.removeFromParent()
        photodiodeHolder = nil
        photodiode = nil
        bayerFilter = nil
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
        applySignalTransform(in: group)
        applyPhotodiode(in: scene, group: group)

        if removeAssetLights {
            stripLights(from: group)
        }

        fitGroup(group, in: parent)
    }

    private static func signalEntities(in group: Entity) -> [Entity] {
        var names = Array(waveChannels.keys) + Array(squareChannels.keys)
        names.append(wallName)
        return names.compactMap { findDescendant(named: $0, in: group) }
    }

    private static func applySignalTransform(in group: Entity) {
        guard groupSignals else { return }
        guard signalScale != 1 || signalOffset != .zero else { return }

        let entities = signalEntities(in: group)
        guard !entities.isEmpty else { return }

        var bounds: BoundingBox?
        for entity in entities {
            let box = entity.visualBounds(relativeTo: group)
            guard box.extents.x > 0 || box.extents.y > 0 || box.extents.z > 0 else { continue }
            bounds = bounds.map { $0.union(box) } ?? box
        }

        guard let pivot = bounds?.center else { return }

        for entity in entities {
            let here = entity.position(relativeTo: group)
            entity.setPosition(pivot + (here - pivot) * signalScale + signalOffset, relativeTo: group)
            entity.transform.scale *= signalScale
        }

        if logPlacement {
            print("Step4 signal group: scale \(signalScale)  offset \(signalOffset)  pivot \(pivot)  entity \(entities.count)")
        }
    }

    private static func contentBounds(of group: Entity, relativeTo reference: Entity) -> BoundingBox? {
        var result: BoundingBox?
        for child in group.children where child !== photodiodeHolder {
            let bounds = child.visualBounds(relativeTo: reference)
            guard bounds.extents.x > 0 || bounds.extents.y > 0 || bounds.extents.z > 0 else { continue }
            result = result.map { $0.union(bounds) } ?? bounds
        }
        return result
    }

    static func fitGroup(_ group: Entity, in parent: Entity) {
        let base = authored ?? group.transform
        authored = base
        group.transform = base

        if let degrees = rotationDegrees {
            let radians = degrees * (.pi / 180)
            group.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                              * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                              * simd_quatf(angle: radians.z, axis: [0, 0, 1])
        }

        guard let raw = contentBounds(of: group, relativeTo: parent), raw.extents.y > 0 else { return }

        let scale = targetHeight.map { $0 / raw.extents.y } ?? groupScale
        group.transform.scale = base.scale * scale

        guard let scaled = contentBounds(of: group, relativeTo: parent) else { return }
        let waveCentre = waveClusterCentre(in: group, relativeTo: parent)

        if centreOnTarget {
            var reference = scaled.center
            if centreOnWaves, let waveCentre {
                reference.x = waveCentre.x
                reference.z = waveCentre.z
            }
            group.position += (centrePosition - reference) + positionOffset
        } else {
            group.position += positionOffset
        }

        if logPlacement {
            let final = contentBounds(of: group, relativeTo: parent) ?? scaled
            print("""
            Step4 placement:
              content extents \(raw.extents)
              scale \(scale)
              final extents \(final.extents)
              bbox centre   x \(final.center.x)  z \(final.center.z)
              wave centre   x \(waveClusterCentre(in: group, relativeTo: parent).map { "\($0.x)" } ?? "-")  z \(waveClusterCentre(in: group, relativeTo: parent).map { "\($0.z)" } ?? "-")
              centreOnWaves \(centreOnWaves)
            """)
        }
    }

    private static func waveClusterCentre(in group: Entity, relativeTo reference: Entity) -> SIMD3<Float>? {
        var sum = SIMD3<Float>.zero
        var count: Float = 0

        for name in waveChannels.keys {
            guard let wave = findDescendant(named: name, in: group) else { continue }
            sum += wave.position(relativeTo: reference)
            count += 1
        }

        guard count > 0 else { return nil }
        return sum / count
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

    private static var photodiodeHolder: Entity?

    private static var photodiodeGeneration = 0

    static func cancelPhotodiode() {
        photodiodeGeneration += 1
    }

    private static func applyPhotodiode(in scene: Entity, group: Entity) {
        guard showPhotodiode else {
            photodiodeHolder?.isEnabled = false
            return
        }

        if photodiodeHolder?.parent == nil {
            guard let source = findDescendant(named: photodiodeSourceGroup, in: scene)
                .flatMap({ findDescendant(named: photodiodeName, in: $0) }) else { return }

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

            if showBayerFilter,
               let filterSource = findDescendant(named: photodiodeSourceGroup, in: scene)
                .flatMap({ findDescendant(named: bayerFilterName, in: $0) }) {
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

    private static func placePhotodiode(_ holder: Entity, in group: Entity) {
        var waveBounds: BoundingBox?
        for name in waveChannels.keys {
            guard let wave = findDescendant(named: name, in: group) else { continue }
            let bounds = wave.visualBounds(relativeTo: group)
            guard bounds.extents.y > 0 else { continue }
            waveBounds = waveBounds.map { $0.union(bounds) } ?? bounds
        }

        guard let waves = waveBounds, waves.extents.y > 0 else {
            if logPlacement { print("Step4 photodiode: rgb wave bounds kosong") }
            return
        }

        holder.isEnabled = true
        holder.transform = .identity

        let gauge = photodiode ?? holder
        var measured = gauge.visualBounds(relativeTo: group)
        guard measured.extents.y > 0 else {
            if logPlacement { print("Step4 photodiode: bounds kosong") }
            return
        }

        var matched = false

        if photodiodeMatchStep3,
           let step3Height = BayerFilterStepFactory.photodiodeRestExtents?.y,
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
            let wanted = photodiodeHeightFraction.map { waves.extents.y * $0 }
                ?? measured.extents.y * photodiodeScale
            if wanted > 0 {
                holder.transform.scale = SIMD3(repeating: wanted / measured.extents.y)
                measured = gauge.visualBounds(relativeTo: group)
            }
        }

        let target: Float
        switch photodiodeSide {
        case .beyondWaveTop:
            target = waves.max.y + photodiodeGap + measured.extents.y / 2
        case .beyondWaveBottom:
            target = waves.min.y - photodiodeGap - measured.extents.y / 2
        case .waveCentre:
            target = waves.center.y
        }

        holder.position += SIMD3(waves.center.x - measured.center.x,
                                  target - measured.center.y,
                                  waves.center.z - measured.center.z)
        holder.position += photodiodeOffset

        if let filter = bayerFilter {
            filter.isEnabled = showBayerFilter
            filter.position = (BayerFilterStepFactory.filterRestPosition) + bayerFilterOffset
        }

        if logPlacement, let filter = bayerFilter, showBayerFilter {
            let d = gauge.visualBounds(relativeTo: group)
            let f = filter.visualBounds(relativeTo: group)
            print("Step4 bayer filter: photodiode tinggi \(d.extents.y)  filter tinggi \(f.extents.y)  rasio \(f.extents.y / max(d.extents.y, 0.0001))")
        }

        if logPlacement {
            let placed = holder.visualBounds(relativeTo: group)
            print("""
            Step4 photodiode:
              rgb wave   y \(waves.min.y) .. \(waves.max.y)
              target y   \(target)
              photodiode y \(placed.min.y) .. \(placed.max.y)   tinggi \(placed.extents.y)
              holder scale \(holder.transform.scale.y)  position \(holder.position)
              match step3 \(matched)  target step3 height \(BayerFilterStepFactory.photodiodeRestExtents?.y ?? -1)
              side \(photodiodeSide)
            """)
        }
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
