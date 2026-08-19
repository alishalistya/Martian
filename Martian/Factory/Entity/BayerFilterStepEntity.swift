//
//  BayerFilterStepEntity.swift
//  Martian
//

import RealityKit
import Foundation

/// One filter colour on the Bayer grid.
enum BayerCellFilter: CaseIterable {
    case red, green, blue, clear
}

/// One cell of the grid, with the light bar arriving at it and the one leaving it.
struct BayerCell {
    let filter: BayerCellFilter
    let row: Int
    let column: Int
    let position: SIMD3<Float>
    let incoming: Entity
    let through: Entity
    let passesLight: Bool
    let lengthFactor: Float
}

/// Everything `BayerStepAnimator` needs to run the step.
struct BayerFilterStepEntities {
    let step3: Entity
    let filter: Entity?
    let cells: [BayerCell]

    let incomingTravel: Float
    let throughTravel: Float
}

enum BayerFilterStepError: Error {
    case missingPrim(String)
}

/// Builds step 3 of the explainer: light bars falling onto the Bayer filter, colour by colour.
enum BayerFilterStepFactory {
    private static let groupScale: Float = 0.2
    private static let groupPosition = SIMD3<Float>(0, 0.0085, 0)
    private static let groupRotationDegrees = SIMD3<Float>(180, 0, 0)

    private static func groupRotation() -> simd_quatf {
        let radians = groupRotationDegrees * (.pi / 180)
        return simd_quatf(angle: radians.x, axis: [1, 0, 0])
             * simd_quatf(angle: radians.y, axis: [0, 1, 0])
             * simd_quatf(angle: radians.z, axis: [0, 0, 1])
    }

    private static let filterPosition = SIMD3<Float>(0, 0, 0)
    private static let filterScale: Float = 0.08

    static private(set) var filterRestBounds: BoundingBox?

    static func clearFilterRestBounds() {
        filterRestBounds = nil
    }

    private static let photodiodeEntityName = "Comp___Photodiode"
    private static let photodiodeScale: Float = 0.8

    /// The authored photodiode is translucent and single-sided, which reads as a hole in AR.
    private static func makeOpaque(_ root: Entity) {
        func visit(_ entity: Entity) {
            if var model = entity.components[ModelComponent.self] {
                model.materials = model.materials.map { material in
                    guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                    pbr.blending = .opaque
                    pbr.opacityThreshold = nil
                    pbr.faceCulling = .none
                    return pbr
                }
                entity.components.set(model)
            }
            for child in entity.children { visit(child) }
        }
        visit(root)
    }

    private static var photodiodeBaseScale: SIMD3<Float>?
    private static var photodiodeBasePosition: SIMD3<Float>?

    static private(set) var photodiodeRestPosition: SIMD3<Float>?
    static private(set) var photodiodeRestScale: SIMD3<Float>?
    static private(set) var photodiodeRestExtents: SIMD3<Float>?

    private static let assemblyStartScaleFactor: Float = 0.3
    private static let assemblyStartOffset = SIMD3<Float>(0, -0.06, 0)
    private static let assemblyGrowDuration: TimeInterval = 2.03

    static let filterRestScale: Float = 0.025
    static let filterRestPosition = SIMD3<Float>(0, -0.05, -0.0015)

    private static let filterGrowDuration: TimeInterval = 2.03

    /// The bars wait for the assembly to finish growing in before they start falling.
    static var barStartDelay: TimeInterval { assemblyGrowDuration + filterGrowDuration }

    private static let incomingTravel: Float = 0.032
    static let throughTravel: Float = 0.028

    /// How far a blocked bar flattens against the filter, and the lift that keeps it clear of it.
    static let blockedSquashScale: Float = 0.02
    static let blockedSquashLift: Float = -0.004

    static let incomingDuration: TimeInterval = 1.8
    static let throughDuration: TimeInterval = 1.8
    static let holdDuration: TimeInterval = 2.0

    static var cycleDuration: TimeInterval {
        incomingDuration + throughDuration + holdDuration
    }

    /// Blender lights ride along in the asset and blow out the AR scene.
    static func stripLights(from root: Entity) {
        func visit(_ entity: Entity) {
            entity.components.remove(PointLightComponent.self)
            entity.components.remove(SpotLightComponent.self)
            entity.components.remove(DirectionalLightComponent.self)
            for child in entity.children { visit(child) }
        }
        visit(root)
    }

    private static let minimumThroughLengthFactor: Float = 0.25

    /// A channel that passes little light gets a correspondingly short bar leaving the filter.
    static func lengthFactor(passing: Int, outOf total: Int) -> Float {
        guard total > 0 else { return 1 }
        let share = min(max(Float(passing) / Float(total), 0), 1)
        return minimumThroughLengthFactor + (1 - minimumThroughLengthFactor) * share
    }

    static func applyThroughBarLengths(to cells: [BayerCell]) {
        for cell in cells where cell.passesLight {
            cell.through.transform.scale.y *= cell.lengthFactor
        }
    }

    static func applyBarScaleMatch(to cells: [BayerCell]) {
        for cell in cells {
            cell.incoming.transform.scale = cell.through.transform.scale
        }
    }

    private static let barGridScale: Float = 0.80

    /// Pulls the authored bar grid in around the filter, thinning the bars by the same amount.
    static func applyBarGrid(to entities: BayerFilterStepEntities) {
        let step3 = entities.step3
        let bars = entities.cells.flatMap { [$0.incoming, $0.through] }
        guard !bars.isEmpty else { return }

        let pivot: SIMD3<Float>
        if let bounds = filterRestBounds {
            pivot = bounds.center
        } else {
            var sum = SIMD3<Float>.zero
            for bar in bars { sum += bar.position(relativeTo: step3) }
            pivot = sum / Float(bars.count)
        }

        for bar in bars {
            let p = bar.position(relativeTo: step3)
            bar.setPosition(SIMD3(pivot.x + (p.x - pivot.x) * barGridScale,
                                   p.y,
                                   pivot.z + (p.z - pivot.z) * barGridScale),
                             relativeTo: step3)
            bar.transform.scale.x *= barGridScale
            bar.transform.scale.z *= barGridScale
        }
    }

    private static let step3GroupName = "Step3Components"
    private static let filterName = "bayer_filter"

    private static let variants: [(group: String, filter: BayerCellFilter)] = [
        ("Light_Red", .red),
        ("Light_Green", .green),
        ("Light_Blue", .blue),
        ("Light_White", .clear)
    ]

    static func applyGroupVisibility(in scene: Entity) {
        guard let step3 = scene.descendant(named: step3GroupName) else { return }
        for variant in variants {
            guard let group = child(named: variant.group, of: step3) else { continue }
            group.isEnabled = true
            child(named: "LightNotThrough", of: group)?.isEnabled = false
        }
        applyStaging(in: step3)
    }

    /// Sizes and squares up the step group, and records the rest poses the later steps reuse.
    @discardableResult
    static func applyStaging(in step3: Entity) -> Entity? {
        stripLights(from: step3)

        let filter = child(named: filterName, of: step3)
        filter?.position = filterPosition
        filter?.transform.scale = SIMD3(repeating: filterScale)

        if let diode = child(named: photodiodeEntityName, of: step3) {
            let baseScale = photodiodeBaseScale ?? diode.transform.scale
            photodiodeBaseScale = baseScale
            diode.transform.scale = baseScale * photodiodeScale

            let basePosition = photodiodeBasePosition ?? diode.position
            photodiodeBasePosition = basePosition
            diode.position = basePosition
            photodiodeRestPosition = diode.position
            photodiodeRestScale = diode.transform.scale

            makeOpaque(diode)
        }

        filterRestBounds = filter.map { $0.visualBounds(relativeTo: step3) }

        step3.transform.scale = SIMD3(repeating: groupScale)
        step3.position = groupPosition
        step3.orientation = simd_quatf(angle: 0, axis: [0, 1, 0])

        let rotation = groupRotation()

        // The flip is around the group's origin, so undo the shift it puts on the contents.
        guard let parent = step3.parent else {
            step3.orientation = rotation
            return filter
        }

        let before = step3.visualBounds(relativeTo: parent).center
        step3.orientation = rotation
        let after = step3.visualBounds(relativeTo: parent).center

        let delta = before - after
        if delta.x.isFinite, delta.y.isFinite, delta.z.isFinite {
            step3.position = groupPosition + delta
        }

        capturePhotodiodeExtents(in: step3, relativeTo: parent)

        return filter
    }

    /// Step 4 rebuilds the photodiode at this size, so the two steps read as the same part.
    private static func capturePhotodiodeExtents(in step3: Entity, relativeTo reference: Entity) {
        guard let diode = child(named: photodiodeEntityName, of: step3) else { return }

        let extents = diode.visualBounds(relativeTo: reference).extents
        if extents.y > 0 {
            photodiodeRestExtents = extents
        }
    }

    private static var entranceGeneration = 0

    /// Drops the pending entrance moves when the step is left.
    static func cancelEntranceAnimations() {
        entranceGeneration += 1
    }

    /// Grows the photodiode and filter in from small, then floats the filter to its final pose.
    static func playEntranceAnimations(in scene: Entity) {
        guard let step3 = scene.descendant(named: step3GroupName),
              let diode = child(named: photodiodeEntityName, of: step3) else { return }

        entranceGeneration += 1
        let token = entranceGeneration

        let pivot = diode.position
        let factor = assemblyStartScaleFactor

        func startPose(for target: Transform) -> Transform {
            var start = target
            start.scale = target.scale * factor
            start.translation = pivot + (target.translation - pivot) * factor + assemblyStartOffset
            return start
        }

        let diodeTarget = diode.transform
        playEntrance(diode, from: startPose(for: diodeTarget), to: diodeTarget,
                     duration: assemblyGrowDuration)

        guard let filter = child(named: filterName, of: step3) else { return }

        let filterFinal = filter.transform

        var filterRest = filterFinal
        filterRest.scale = SIMD3(repeating: filterRestScale)
        filterRest.translation = filterRestPosition

        playEntrance(filter, from: startPose(for: filterRest), to: filterRest,
                     duration: assemblyGrowDuration)

        scheduleMove(filter, to: filterFinal, duration: filterGrowDuration,
                     delay: assemblyGrowDuration, token: token)
    }

    private static func playEntrance(_ entity: Entity,
                                      from start: Transform,
                                      to target: Transform,
                                      duration: TimeInterval) {
        entity.transform = start
        entity.move(to: target,
                     relativeTo: entity.parent,
                     duration: duration,
                     timingFunction: .easeInOut)
    }

    private static func scheduleMove(_ entity: Entity,
                                      to target: Transform,
                                      duration: TimeInterval,
                                      delay: TimeInterval,
                                      token: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak entity] in
            guard let entity, token == entranceGeneration else { return }
            entity.move(to: target,
                         relativeTo: entity.parent,
                         duration: duration,
                         timingFunction: .easeInOut)
        }
    }

    /// Pairs every incoming bar with the one leaving below it and decides which cells pass light.
    static func make(reading: RGBReading, in scene: Entity) throws -> BayerFilterStepEntities {
        guard let step3 = scene.descendant(named: step3GroupName) else {
            throw BayerFilterStepError.missingPrim(step3GroupName)
        }

        var collected: [(filter: BayerCellFilter, position: SIMD3<Float>, incoming: Entity, through: Entity)] = []

        for variant in variants {
            guard let group = child(named: variant.group, of: step3) else {
                throw BayerFilterStepError.missingPrim(variant.group)
            }
            group.isEnabled = true

            child(named: "LightNotThrough", of: group)?.isEnabled = false

            guard let incomingGroup = child(named: "LightBars", of: group),
                  let throughGroup = child(named: "ThroughLight", of: group) else {
                throw BayerFilterStepError.missingPrim("\(variant.group)/LightBars|ThroughLight")
            }

            let incomingBars = Array(incomingGroup.children)
            let throughBars = Array(throughGroup.children)
            guard !incomingBars.isEmpty, !throughBars.isEmpty else {
                throw BayerFilterStepError.missingPrim("\(variant.group) bars")
            }

            for incoming in incomingBars {
                let position = incoming.position(relativeTo: step3)
                guard let through = nearest(to: position, in: throughBars, relativeTo: step3) else { continue }
                collected.append((variant.filter, position, incoming, through))
            }
        }

        let filterEntity = applyStaging(in: step3)

        let xs = uniqueSorted(collected.map { $0.position.x })
        let zs = uniqueSorted(collected.map { $0.position.z }).reversed().map { $0 }

        var passing = Set<Int>()
        var lengthFactors: [BayerCellFilter: Float] = [:]
        for filter in BayerCellFilter.allCases {
            let indices = collected.indices
                .filter { collected[$0].filter == filter }
                .sorted {
                    let a = collected[$0].position, b = collected[$1].position
                    return (a.z, a.x) > (b.z, b.x)
                }
            let count = passingCellCount(for: filter, reading: reading, cellCount: indices.count)
            lengthFactors[filter] = lengthFactor(passing: count, outOf: indices.count)
            for offset in spreadIndices(count: count, outOf: indices.count) {
                passing.insert(indices[offset])
            }
        }

        var cells: [BayerCell] = []
        for (index, item) in collected.enumerated() {
            let passes = passing.contains(index)
            item.through.isEnabled = false
            item.incoming.isEnabled = true

            cells.append(BayerCell(filter: item.filter,
                                    row: nearestIndex(of: item.position.z, in: zs),
                                    column: nearestIndex(of: item.position.x, in: xs),
                                    position: item.position,
                                    incoming: item.incoming,
                                    through: item.through,
                                    passesLight: passes,
                                    lengthFactor: lengthFactors[item.filter] ?? 1))
        }

        for item in collected {
            item.incoming.transform.scale = item.through.transform.scale
        }

        let travel = resolveIncomingTravel(filter: filterEntity,
                                            sampleBar: collected.first?.incoming,
                                            in: step3)

        return BayerFilterStepEntities(step3: step3,
                                        filter: filterEntity,
                                        cells: cells.sorted { ($0.row, $0.column) < ($1.row, $1.column) },
                                        incomingTravel: travel,
                                        throughTravel: throughTravel)
    }

    /// Measures the drop from the bars to the filter's top rather than trusting the authored gap.
    private static func resolveIncomingTravel(filter: Entity?, sampleBar: Entity?, in step3: Entity) -> Float {
        guard let filter, let sampleBar else { return incomingTravel }

        let filterBounds = filter.visualBounds(relativeTo: step3)
        let barBounds = sampleBar.visualBounds(relativeTo: step3)

        guard filterBounds.extents.y > 0, barBounds.extents.y > 0 else { return incomingTravel }

        let travel = barBounds.min.y - filterBounds.max.y
        return travel > 0 ? travel : incomingTravel
    }

    /// A channel's share of the reading, as a count of grid cells that let light through.
    static func passingCellCount(for filter: BayerCellFilter, reading: RGBReading, cellCount: Int) -> Int {
        let fraction: Float
        switch filter {
        case .red:   fraction = Float(reading.r) / 255
        case .green: fraction = Float(reading.g) / 255
        case .blue:  fraction = Float(reading.b) / 255
        case .clear: fraction = Float(reading.r + reading.g + reading.b) / (3 * 255)
        }
        let clamped = min(max(fraction, 0), 1)
        return Int((clamped * Float(cellCount)).rounded())
    }

    /// Spreads the passing cells across the grid instead of bunching them at one end.
    private static func spreadIndices(count: Int, outOf total: Int) -> [Int] {
        guard count > 0, total > 0 else { return [] }
        guard count < total else { return Array(0..<total) }
        return (0..<count).map { Int((Float($0) * Float(total) / Float(count)).rounded(.down)) }
    }

    private static func nearest(to position: SIMD3<Float>, in candidates: [Entity], relativeTo reference: Entity) -> Entity? {
        var best: Entity?
        var bestDistance = Float.greatestFiniteMagnitude
        for candidate in candidates {
            let other = candidate.position(relativeTo: reference)
            let dx = other.x - position.x
            let dz = other.z - position.z
            let distance = dx * dx + dz * dz
            if distance < bestDistance {
                bestDistance = distance
                best = candidate
            }
        }
        return best
    }

    private static func uniqueSorted(_ values: [Float], tolerance: Float = 0.004) -> [Float] {
        var result: [Float] = []
        for value in values.sorted() {
            if let last = result.last, abs(value - last) < tolerance { continue }
            result.append(value)
        }
        return result
    }

    private static func nearestIndex(of value: Float, in values: [Float]) -> Int {
        var bestIndex = 0
        var bestDistance = Float.greatestFiniteMagnitude
        for (index, candidate) in values.enumerated() {
            let distance = abs(candidate - value)
            if distance < bestDistance {
                bestDistance = distance
                bestIndex = index
            }
        }
        return bestIndex
    }

    private static func child(named name: String, of parent: Entity) -> Entity? {
        parent.children.first { $0.name == name }
    }
}
