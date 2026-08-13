//
//  BayerFilterStepEntity.swift
//  Martian
//

import RealityKit
import Foundation

/// Which colour filter covers one cell of the mosaic.
///
/// The asset is an RGBW colour filter array (its mesh is named `RGBWFilter` and its texture
/// is a red/green/blue/white palette), matching sensors like the TCS34725. The clear cell
/// passes every wavelength and stands in for the sensor's "total light" channel.
enum BayerCellFilter: CaseIterable {
    case red, green, blue, clear
}

/// One cell of the 8x8 filter array, together with the two authored bars that represent it:
/// the white bar arriving from above, and the coloured bar continuing below the filter.
struct BayerCell {
    let filter: BayerCellFilter
    let row: Int
    let column: Int
    /// Position of the cell relative to `Step3Components`.
    let position: SIMD3<Float>
    let incoming: Entity
    let through: Entity
    let passesLight: Bool
}

struct BayerFilterStepEntities {
    let step3: Entity
    let filter: Entity?
    let cells: [BayerCell]

    /// Distance the white bars descend to land on the filter. Resolved at build time —
    /// measured from the filter when `autoAlignBarsToFilter` is on, otherwise the manual
    /// `incomingTravel` value.
    let incomingTravel: Float
    /// Distance the coloured bars continue below the filter.
    let throughTravel: Float

    var passingCells: [BayerCell] { cells.filter(\.passesLight) }
    var blockedCells: [BayerCell] { cells.filter { !$0.passesLight } }
}

enum BayerFilterStepError: Error {
    case missingPrim(String)
}

/// Drives Step 3 from the measured colour instead of the authored `Step3_*` timelines.
///
/// The authored timelines send every bar through and tint it one colour, which reads as
/// "the filter dyes the light". Physically the filter *selects*: each cell only passes the
/// band its own filter matches, so how many bars get through per colour should follow the
/// locked RGB reading. That count is what this computes.
enum BayerFilterStepFactory {

    // MARK: - Overall size and placement of the Step 3 assembly

    /// Uniform scale of `Step3Components` — the filter and all 128 bars are children of it,
    /// so this resizes the whole assembly at once and they stay aligned with each other.
    ///
    /// The asset authors this at 5. Lower it to shrink everything; it only affects Step 3,
    /// since the other steps live under their own `Step*Components` groups.
    static var groupScale: Float = 0.2

    /// Where the whole assembly sits, relative to the loaded scene's root.
    ///
    /// Worth adjusting alongside `groupScale`: the group scales about its own origin, so
    /// shrinking it also pulls the bars down toward that origin.
    static var groupPosition = SIMD3<Float>(0, 0.005, 0)

    /// Rotation of the whole assembly, in degrees around X, Y and Z, applied in that order.
    ///
    /// `(180, 0, 0)` flips it end over end, so the beam travels upward into the sensor —
    /// which is the direction reflected light actually arrives from. `(0, 180, 0)` spins it
    /// in place instead, which mainly shifts where each RGBW colour sits in the mosaic.
    ///
    /// The animation needs no changes to follow this: bars move along their own local -Y, so
    /// rotating the parent carries their motion with it.
    static var groupRotationDegrees = SIMD3<Float>(180, 0, 0)

    /// Keeps the assembly visually in place when rotated.
    ///
    /// A group rotates about its own origin, and these bars sit well above theirs — so a
    /// 180° flip would otherwise swing the whole thing to the opposite side and out of frame.
    /// With this on, the shift is measured and cancelled out so only the orientation changes.
    static var keepAssemblyCentredOnRotate = true

    /// Builds the group orientation from `groupRotationDegrees`.
    static func groupRotation() -> simd_quatf {
        let radians = groupRotationDegrees * (.pi / 180)
        return simd_quatf(angle: radians.x, axis: [1, 0, 0])
             * simd_quatf(angle: radians.y, axis: [0, 1, 0])
             * simd_quatf(angle: radians.z, axis: [0, 0, 1])
    }

    // MARK: - Filter placement (tune these to move the filter)

    /// Where the filter sits inside `Step3Components`, in that group's local units.
    ///
    /// The asset's rest position is `(0, 0, 0)`, but the authored `Step3_*` timeline moved
    /// it to `(0, 0.02, 0)` as its first action — that move is part of the intended staging,
    /// so it's applied here instead. Note `Step3Components` carries a 5x scale, so 0.01 here
    /// is 5 cm in the world.
    static var filterPosition = SIMD3<Float>(0, 0.02, 0)

    /// Extra nudge applied on top of `filterPosition`. Handy for eyeballing alignment
    /// without losing the reference value above.
    static var filterOffset = SIMD3<Float>.zero

    /// When true, how far the white bars descend is measured from the filter's actual top
    /// surface, so moving the filter automatically keeps the bars landing on it.
    /// Turn off to drive the distance manually with `incomingTravel`.
    static var autoAlignBarsToFilter = true

    /// Clearance left between the bottom of a bar and the filter surface. Positive stops the
    /// bars just above the filter; negative lets them bite into it.
    static var filterContactGap: Float = 0

    // MARK: - Motion tunables

    /// Manual descend distance, used when `autoAlignBarsToFilter` is off.
    /// The default came from the authored `Step3_*` timeline.
    static var incomingTravel: Float = 0.032
    /// How far the coloured bars continue below the filter, toward the photodiodes.
    static var throughTravel: Float = 0.028

    /// How far a blocked bar collapses when the filter absorbs it. Its bottom face stays
    /// planted on the filter, so it reads as the light being eaten at the surface.
    ///
    /// Clamped to `minimumSquashScale` — see there for why 0 is not a legal value.
    static var blockedSquashFactor: Float = 0

    /// Floor for the squash, because a scale axis of exactly 0 is not safe to animate to.
    ///
    /// A zero scale makes the transform matrix singular, and decomposing it back into
    /// rotation + scale normalises a zero-length basis vector — the rotation that falls out
    /// is arbitrary, which shows up as the bar spinning while it flattens.
    /// To make the light vanish entirely, use `hideBlockedBarsAfterSquash` instead.
    static var minimumSquashScale: Float = 0.02

    /// Hides each blocked bar once its collapse finishes. This is the correct way to make
    /// absorbed light disappear completely, rather than squashing to zero.
    static var hideBlockedBarsAfterSquash = false

    /// Lifts a collapsed bar clear of the filter surface.
    ///
    /// A fully flattened bar ends up coplanar with the filter's top face, and two coplanar
    /// surfaces z-fight — the flickering you get at very low squash factors. A fraction of a
    /// millimetre of separation is enough to resolve the depth test.
    static var blockedSquashLift: Float = -0.004

    static var incomingDuration: TimeInterval = 1.8
    static var throughDuration: TimeInterval = 1.8
    /// Pause at the end of a cycle before everything resets and replays.
    static var holdDuration: TimeInterval = 0.9

    /// Prints the measured alignment numbers once per build — useful while tuning.
    static var logAlignment = true

    /// Strips the light that shipped inside `bayer_filter.usdz`.
    ///
    /// The asset was exported from Blender with the scene's default lamp still in it — a
    /// `SphereLight` at `/root/Light/Light`, intensity 318, radius 0.1. RealityKit imports
    /// that as a real light, so simply showing Step 3 floods the whole AR scene. Step 2's
    /// assets carry no light, which is why only Step 3 looks blown out.
    static var removeAssetLights = true

    /// Removes any light components found under `root`.
    ///
    /// Scoped to `Step3Components` by its caller on purpose: Step 1's light ray relies on a
    /// real `SpotLightComponent`, and that lives under `Step1Components`.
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

    /// Gives each arriving white bar the same scale as the coloured bar it hands off to.
    ///
    /// The asset authors them differently — white is `(1, 3, 1)`, coloured `(0.9, 2.25, 0.9)` —
    /// so without this the beam visibly changes thickness and length the moment it crosses
    /// the filter, which reads as two separate objects instead of one beam passing through.
    static var matchIncomingBarToThrough = true

    /// Applies `matchIncomingBarToThrough` to an already-built set of cells.
    ///
    /// Has to be re-applied on every entry to Step 3: `restoreBaseline` resets transforms
    /// across the scene to the authored pose, which would undo the match.
    static func applyBarScaleMatch(to cells: [BayerCell]) {
        guard matchIncomingBarToThrough else { return }
        for cell in cells {
            cell.incoming.transform.scale = cell.through.transform.scale
        }
    }

    // MARK: - Asset layout

    private static let step3GroupName = "Step3Components"
    private static let filterName = "bayer_filter"

    /// The four authored variants and the filter colour each one represents.
    ///
    /// These are NOT four alternative versions of the same grid — each group is offset by
    /// half the bar pitch, so together they interleave into a single 8x8 mosaic of 64 cells,
    /// 16 per colour. The RGBW pattern therefore comes from the asset itself and is never
    /// hardcoded here.
    private static let variants: [(group: String, filter: BayerCellFilter)] = [
        ("Light_Red", .red),
        ("Light_Green", .green),
        ("Light_Blue", .blue),
        ("Light_White", .clear)
    ]

    // MARK: - Building

    /// Re-applies the group-level visibility this step depends on: all four variants shown,
    /// their authored "blocked" bars hidden.
    ///
    /// Must run on every entry to Step 3, not just at build time — `restoreBaseline` resets
    /// `isEnabled` across the scene to the authored state, which would otherwise bring the
    /// unused `LightNotThrough` bars back.
    static func applyGroupVisibility(in scene: Entity) {
        guard let step3 = findDescendant(named: step3GroupName, in: scene) else { return }
        for variant in variants {
            guard let group = child(named: variant.group, of: step3) else { continue }
            group.isEnabled = true
            child(named: "LightNotThrough", of: group)?.isEnabled = false
        }
        // Staging is also part of what `restoreBaseline` would otherwise undo on every
        // step change, so it has to be re-applied here rather than only at build time.
        applyStaging(in: step3)
    }

    /// Applies the Step 3 staging: overall size and placement of the group, and the filter's
    /// position within it. Returns the filter entity.
    @discardableResult
    static func applyStaging(in step3: Entity) -> Entity? {
        // Kill the asset's stowaway lamp before anything else, so entering Step 3 doesn't
        // light up the whole scene.
        let removedLights = stripLights(from: step3)
        if removedLights > 0, logAlignment {
            print("BayerFilterStep: removed \(removedLights) light component(s) from \(step3GroupName)")
        }

        // Place the filter first - it's part of what gets measured when compensating for
        // the rotation below.
        let filter = child(named: filterName, of: step3)
        filter?.position = filterPosition + filterOffset

        step3.transform.scale = SIMD3(repeating: groupScale)
        step3.position = groupPosition
        step3.orientation = simd_quatf(angle: 0, axis: [0, 1, 0])

        let rotation = groupRotation()

        guard keepAssemblyCentredOnRotate, let parent = step3.parent else {
            step3.orientation = rotation
            return filter
        }

        // Measure where the assembly sits before and after rotating, then cancel the shift.
        // Done by measurement rather than arithmetic because the pivot depends on where the
        // bars happen to sit inside the group, which the asset decides, not us.
        let before = step3.visualBounds(relativeTo: parent).center
        step3.orientation = rotation
        let after = step3.visualBounds(relativeTo: parent).center

        let delta = before - after
        if delta.x.isFinite, delta.y.isFinite, delta.z.isFinite {
            step3.position = groupPosition + delta
        }

        return filter
    }

    /// Prepares Step 3 for `reading` by enabling exactly the bars that should pass.
    ///
    /// Nothing is cloned: the 64 coloured bars already exist in the scene at the right
    /// positions with the right materials, so this reuses them and only decides which are
    /// visible.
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

            // The three authored "blocked" bars aren't used - blocked cells are shown by
            // stopping the incoming bar at the filter instead.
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

            // Pair each arriving bar with the coloured bar sitting under the same cell.
            // Matching by position rather than array order, since the two groups were
            // authored separately and their child order needn't agree.
            for incoming in incomingBars {
                let position = incoming.position(relativeTo: step3)
                guard let through = nearest(to: position, in: throughBars, relativeTo: step3) else { continue }
                collected.append((variant.filter, position, incoming, through))
            }
        }

        // Staged only now that every variant is enabled: the rotation compensation measures
        // the assembly's bounds, which would come out wrong if part of it were still hidden.
        // Safe to defer — the positions gathered above are relative to `step3`, so the
        // group's own transform doesn't affect them.
        let filterEntity = applyStaging(in: step3)

        // Derive the grid from the combined positions of all four variants.
        let xs = uniqueSorted(collected.map { $0.position.x })
        let zs = uniqueSorted(collected.map { $0.position.z }).reversed().map { $0 }  // row 0 = far side

        // Decide which cells pass, per filter colour.
        var passing = Set<Int>()
        for filter in BayerCellFilter.allCases {
            let indices = collected.indices
                .filter { collected[$0].filter == filter }
                .sorted {
                    let a = collected[$0].position, b = collected[$1].position
                    return (a.z, a.x) > (b.z, b.x)
                }
            let count = passingCellCount(for: filter, reading: reading, cellCount: indices.count)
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
                                    passesLight: passes))
        }

        // Match the bar scales before measuring, so the travel distance is computed from the
        // height the bars will actually be drawn at.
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

    /// Works out how far the white bars must drop so their bottom face lands on the filter.
    ///
    /// Measured with `visualBounds` rather than derived from the authored numbers, because
    /// the filter prim carries a compound rotation (`orient` maps its plate normal onto Y),
    /// which makes its height impossible to reason about from the raw scale values alone.
    private static func resolveIncomingTravel(filter: Entity?, sampleBar: Entity?, in step3: Entity) -> Float {
        guard autoAlignBarsToFilter, let filter, let sampleBar else { return incomingTravel }

        let filterBounds = filter.visualBounds(relativeTo: step3)
        let barBounds = sampleBar.visualBounds(relativeTo: step3)

        // Bail out to the manual value if either measurement is degenerate - a disabled or
        // not-yet-realised entity can report empty bounds.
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

        // A negative travel would mean the bars start below the filter - keep the manual
        // value rather than animating them upward.
        return travel > 0 ? travel : incomingTravel
    }

    // MARK: - Cell maths

    /// How many of a filter colour's cells let light through, given the measured colour.
    ///
    /// The fraction is the channel's share of full brightness, so a purple reading passes
    /// most of its red and blue cells but only a few green ones. Clear cells use the mean of
    /// all three channels, standing in for unfiltered total light.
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

    /// Picks `count` indices spread evenly across `total`, so the passing cells scatter over
    /// the whole mosaic instead of bunching into the first rows.
    private static func spreadIndices(count: Int, outOf total: Int) -> [Int] {
        guard count > 0, total > 0 else { return [] }
        guard count < total else { return Array(0..<total) }
        return (0..<count).map { Int((Float($0) * Float(total) / Float(count)).rounded(.down)) }
    }

    // MARK: - Geometry helpers

    private static func nearest(to position: SIMD3<Float>, in candidates: [Entity], relativeTo reference: Entity) -> Entity? {
        var best: Entity?
        var bestDistance = Float.greatestFiniteMagnitude
        for candidate in candidates {
            let other = candidate.position(relativeTo: reference)
            // Compare on the grid plane only - the coloured bars sit slightly lower in Y.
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
