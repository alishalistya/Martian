//
//  BayerFilterStepEntity.swift
//  Martian
//

import RealityKit
import Foundation

enum BayerCellFilter: CaseIterable {
    case red, green, blue, clear
}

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

struct BayerFilterStepEntities {
    let step3: Entity
    let filter: Entity?
    let cells: [BayerCell]

    let incomingTravel: Float
    let throughTravel: Float

    var passingCells: [BayerCell] { cells.filter(\.passesLight) }
    var blockedCells: [BayerCell] { cells.filter { !$0.passesLight } }
}

enum BayerFilterStepError: Error {
    case missingPrim(String)
}

enum BayerFilterStepFactory {
    static var groupScale: Float = 0.2

    static var groupPosition = SIMD3<Float>(0, 0.0085, 0)

    static var groupRotationDegrees = SIMD3<Float>(180, 0, 0)

    static var keepAssemblyCentredOnRotate = true

    static func groupRotation() -> simd_quatf {
        let radians = groupRotationDegrees * (.pi / 180)
        return simd_quatf(angle: radians.x, axis: [1, 0, 0])
             * simd_quatf(angle: radians.y, axis: [0, 1, 0])
             * simd_quatf(angle: radians.z, axis: [0, 0, 1])
    }

    static var filterPosition = SIMD3<Float>(0, 0, 0)

    static var filterOffset = SIMD3<Float>.zero

    static var filterScale: Float = 0.08

    static private(set) var filterRestBounds: BoundingBox?

    static func clearFilterRestBounds() {
        filterRestBounds = nil
    }

    static var photodiodeEntityName = "Comp___Photodiode"

    static var photodiodeScale: Float = 0.8

    static var photodiodeOffset = SIMD3<Float>.zero

    static var forcePhotodiodeOpaque = true

    static var photodiodeDoubleSided = true

    static func makeOpaque(_ root: Entity) {
        guard forcePhotodiodeOpaque else { return }

        func visit(_ entity: Entity) {
            if var model = entity.components[ModelComponent.self] {
                model.materials = model.materials.map { material in
                    guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                    pbr.blending = .opaque
                    pbr.opacityThreshold = nil
                    if photodiodeDoubleSided {
                        pbr.faceCulling = .none
                    }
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

    static private(set) var filterRestExtents: SIMD3<Float>?

    static var animateAssemblyEntrance = true

    static var assemblyStartScaleFactor: Float = 0.3

    static var assemblyStartOffset = SIMD3<Float>(0, -0.06, 0)

    static var assemblyGrowDuration: TimeInterval = 2.03

    static var filterRestScale: Float = 0.025

    static var filterRestPosition = SIMD3<Float>(0, -0.05, -0.0015)

    static var animateFilterGrowth = true
    static var filterGrowDuration: TimeInterval = 2.03

    static var barsWaitForEntrance = true

    static var barStartDelay: TimeInterval {
        guard barsWaitForEntrance, animateAssemblyEntrance else { return 0 }
        return assemblyGrowDuration + (animateFilterGrowth ? filterGrowDuration : 0)
    }

    static var autoAlignBarsToFilter = true

    static var filterContactGap: Float = 0

    static var incomingTravel: Float = 0.032
    static var throughTravel: Float = 0.028

    static var blockedSquashFactor: Float = 0

    static var minimumSquashScale: Float = 0.02

    static var hideBlockedBarsAfterSquash = false

    static var blockedSquashLift: Float = -0.004

    static var incomingDuration: TimeInterval = 1.8
    static var throughDuration: TimeInterval = 1.8
    static var holdDuration: TimeInterval = 2.0

    static var cycleDuration: TimeInterval {
        incomingDuration + throughDuration + holdDuration
    }

    static var logAlignment = true

    static var removeAssetLights = true

    @discardableResult
    static func stripLights(from root: Entity) -> Int {
        guard removeAssetLights else { return 0 }

        var removed = 0
        func visit(_ entity: Entity) {
            if entity.components.has(PointLightComponent.self) {
                entity.components.remove(PointLightComponent.self)
                removed += 1
            }
            if entity.components.has(SpotLightComponent.self) {
                entity.components.remove(SpotLightComponent.self)
                removed += 1
            }
            if entity.components.has(DirectionalLightComponent.self) {
                entity.components.remove(DirectionalLightComponent.self)
                removed += 1
            }
            for child in entity.children { visit(child) }
        }
        visit(root)
        return removed
    }

    static var matchIncomingBarToThrough = true

    static var scaleThroughBarsByChannel = true

    static var minimumThroughLengthFactor: Float = 0.25

    static var throughLengthScale: Float = 1

    static func lengthFactor(passing: Int, outOf total: Int) -> Float {
        guard scaleThroughBarsByChannel, total > 0 else { return throughLengthScale }
        let share = min(max(Float(passing) / Float(total), 0), 1)
        let shape = minimumThroughLengthFactor + (1 - minimumThroughLengthFactor) * share
        return shape * throughLengthScale
    }

    static func applyThroughBarLengths(to cells: [BayerCell]) {
        guard scaleThroughBarsByChannel else { return }
        for cell in cells where cell.passesLight {
            cell.through.transform.scale.y *= cell.lengthFactor
        }
    }

    static func applyBarScaleMatch(to cells: [BayerCell]) {
        guard matchIncomingBarToThrough else { return }
        for cell in cells {
            cell.incoming.transform.scale = cell.through.transform.scale
        }
    }

    static var barGridScale: Float = 0.80

    static var barThicknessScale: Float = 1

    static func applyBarGrid(to entities: BayerFilterStepEntities) {
        let spread = barGridScale
        let thickness = barGridScale * barThicknessScale
        guard spread != 1 || thickness != 1 else { return }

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
            bar.setPosition(SIMD3(pivot.x + (p.x - pivot.x) * spread,
                                   p.y,
                                   pivot.z + (p.z - pivot.z) * spread),
                             relativeTo: step3)
            bar.transform.scale.x *= thickness
            bar.transform.scale.z *= thickness
        }

        if logAlignment {
            print("BayerFilterStep: bar grid spread \(spread), thickness \(thickness), pivot \(pivot)")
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
        guard let step3 = findDescendant(named: step3GroupName, in: scene) else { return }
        for variant in variants {
            guard let group = child(named: variant.group, of: step3) else { continue }
            group.isEnabled = true
            child(named: "LightNotThrough", of: group)?.isEnabled = false
        }
        applyStaging(in: step3)
    }

    @discardableResult
    static func applyStaging(in step3: Entity) -> Entity? {
        let removedLights = stripLights(from: step3)
        if removedLights > 0, logAlignment {
            print("BayerFilterStep: removed \(removedLights) light component(s) from \(step3GroupName)")
        }

        let filter = child(named: filterName, of: step3)
        filter?.position = filterPosition + filterOffset
        filter?.transform.scale = SIMD3(repeating: filterScale)

        if let diode = child(named: photodiodeEntityName, of: step3) {
            let baseScale = photodiodeBaseScale ?? diode.transform.scale
            photodiodeBaseScale = baseScale
            diode.transform.scale = baseScale * photodiodeScale

            let basePosition = photodiodeBasePosition ?? diode.position
            photodiodeBasePosition = basePosition
            diode.position = basePosition + photodiodeOffset
            photodiodeRestPosition = diode.position
            photodiodeRestScale = diode.transform.scale

            makeOpaque(diode)
        }

        filterRestBounds = filter.map { $0.visualBounds(relativeTo: step3) }

        step3.transform.scale = SIMD3(repeating: groupScale)
        step3.position = groupPosition
        step3.orientation = simd_quatf(angle: 0, axis: [0, 1, 0])

        let rotation = groupRotation()

        guard keepAssemblyCentredOnRotate, let parent = step3.parent else {
            step3.orientation = rotation
            if let owner = step3.parent {
                capturePhotodiodeExtents(in: step3, relativeTo: owner)
            }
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

    private static func capturePhotodiodeExtents(in step3: Entity, relativeTo reference: Entity) {
        if let diode = child(named: photodiodeEntityName, of: step3) {
            let extents = diode.visualBounds(relativeTo: reference).extents
            if extents.y > 0 {
                photodiodeRestExtents = extents
            }
        }

        if let filter = child(named: filterName, of: step3), filterScale > 0 {
            let extents = filter.visualBounds(relativeTo: reference).extents
            if extents.y > 0 {
                filterRestExtents = extents * (filterRestScale / filterScale)
            }
        }
    }

    private static var entranceGeneration = 0

    static func cancelEntranceAnimations() {
        entranceGeneration += 1
    }

    static func playEntranceAnimations(in scene: Entity) {
        guard animateAssemblyEntrance,
              let step3 = findDescendant(named: step3GroupName, in: scene),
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
                     duration: assemblyGrowDuration, token: token)

        guard let filter = child(named: filterName, of: step3) else { return }

        let filterFinal = filter.transform

        var filterRest = filterFinal
        filterRest.scale = SIMD3(repeating: filterRestScale)
        filterRest.translation = filterRestPosition

        playEntrance(filter, from: startPose(for: filterRest), to: filterRest,
                     duration: assemblyGrowDuration, token: token)

        guard animateFilterGrowth else { return }
        scheduleMove(filter, to: filterFinal, duration: filterGrowDuration,
                     delay: assemblyGrowDuration, token: token)
    }

    private static func playEntrance(_ entity: Entity,
                                      from start: Transform,
                                      to target: Transform,
                                      duration: TimeInterval,
                                      token: Int) {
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

    static func make(reading: RGBReading, in scene: Entity) throws -> BayerFilterStepEntities {
        guard let step3 = findDescendant(named: step3GroupName, in: scene) else {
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

        if matchIncomingBarToThrough {
            for item in collected {
                item.incoming.transform.scale = item.through.transform.scale
            }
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

    private static func resolveIncomingTravel(filter: Entity?, sampleBar: Entity?, in step3: Entity) -> Float {
        guard autoAlignBarsToFilter, let filter, let sampleBar else { return incomingTravel }

        let filterBounds = filter.visualBounds(relativeTo: step3)
        let barBounds = sampleBar.visualBounds(relativeTo: step3)

        guard filterBounds.extents.y > 0, barBounds.extents.y > 0 else { return incomingTravel }

        let filterTopY = filterBounds.max.y
        let barBottomY = barBounds.min.y
        let travel = barBottomY - (filterTopY + filterContactGap)

        if logAlignment {
            print("""
            BayerFilterStep alignment:
              filter position   = \(filterPosition + filterOffset)
              filter top Y      = \(filterTopY)
              bar bottom Y      = \(barBottomY)
              computed travel   = \(travel)   (manual fallback was \(incomingTravel))
            """)
        }

        return travel > 0 ? travel : incomingTravel
    }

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

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
