//
//  MeshSilhouette.swift
//  Martian
//
//  Traces the outline of an entity's geometry so a 2D overlay can show the
//  real shape of the model rather than a hand-drawn stand-in.
//

import CoreGraphics
import RealityKit
import simd

// Pure geometry, so the tracing can run off the main actor.
nonisolated enum MeshSilhouette {

    // Cells across the grid the projected mesh is rasterised into.
    private static let resolution = 128

    // Cells kept clear around the shape, so no contour runs off the grid unclosed.
    private static let margin = 4

    // Vertices of every triangle under the entity, in the entity's own space.
    @MainActor
    static func triangles(of entity: Entity) -> [SIMD3<Float>] {
        triangles(in: entity, relativeTo: entity)
    }

    /// Closed contours of those triangles seen along their thinnest axis,
    /// in a 0...1 square with the shape's aspect preserved.
    static func contours(from triangles: [SIMD3<Float>]) -> [[CGPoint]] {
        guard triangles.count >= 3 else { return [] }

        let projected = project(triangles)
        let cells = cellCoordinates(of: projected)
        let grid = rasterize(cells)
        let contours = stitch(march(grid))

        return contours
            .map { simplify($0.map(\.point), tolerance: 1) }
            .map { $0.map { CGPoint(x: $0.x / CGFloat(2 * resolution), y: $0.y / CGFloat(2 * resolution)) } }
            .filter(isVisible)
    }

    // MARK: - Geometry

    @MainActor
    private static func triangles(in entity: Entity, relativeTo root: Entity) -> [SIMD3<Float>] {
        var result = entity.components[ModelComponent.self]
            .map { triangles(of: $0.mesh, transform: entity.transformMatrix(relativeTo: root)) } ?? []

        for child in entity.children {
            result += triangles(in: child, relativeTo: root)
        }
        return result
    }

    @MainActor
    private static func triangles(of mesh: MeshResource, transform: simd_float4x4) -> [SIMD3<Float>] {
        let contents = mesh.contents
        var result: [SIMD3<Float>] = []

        for instance in contents.instances {
            guard let model = contents.models[instance.model] else { continue }
            let matrix = transform * instance.transform

            for part in model.parts {
                let positions = part.positions.elements
                guard let indices = part.triangleIndices?.elements else { continue }

                for index in indices where Int(index) < positions.count {
                    let point = matrix * SIMD4<Float>(positions[Int(index)], 1)
                    result.append(SIMD3<Float>(point.x, point.y, point.z))
                }
            }
        }
        return result
    }

    // Flattens along the shallowest axis, which shows the broadest face.
    private static func project(_ triangles: [SIMD3<Float>]) -> [SIMD2<Float>] {
        var lower = triangles[0]
        var upper = triangles[0]
        for point in triangles {
            lower = simd_min(lower, point)
            upper = simd_max(upper, point)
        }

        let extents = upper - lower
        let thinnest = extents.x <= extents.y && extents.x <= extents.z ? 0 : (extents.y <= extents.z ? 1 : 2)
        let (u, v) = thinnest == 0 ? (2, 1) : (thinnest == 1 ? (0, 2) : (0, 1))

        // Screen coordinates grow downwards, so the vertical axis is flipped.
        return triangles.map { SIMD2<Float>($0[u], -$0[v]) }
    }

    // Fits the projection into the grid, leaving a margin so every contour closes.
    private static func cellCoordinates(of projected: [SIMD2<Float>]) -> [SIMD2<Float>] {
        var lower = projected[0]
        var upper = projected[0]
        for point in projected {
            lower = simd_min(lower, point)
            upper = simd_max(upper, point)
        }

        let extents = upper - lower
        let span = max(extents.x, extents.y)
        guard span > 0 else { return [] }

        let scale = Float(resolution - margin) / span
        let center = (lower + upper) / 2
        let middle = SIMD2<Float>(repeating: Float(resolution) / 2)

        return projected.map { ($0 - center) * scale + middle }
    }

    // MARK: - Rasterising

    private static func rasterize(_ cells: [SIMD2<Float>]) -> Grid {
        var grid = Grid(size: resolution)

        for start in stride(from: 0, to: cells.count - 2, by: 3) {
            let triangle = (cells[start], cells[start + 1], cells[start + 2])
            fill(triangle, into: &grid)

            // Edges too, so features thinner than a cell still register.
            trace(triangle.0, triangle.1, into: &grid)
            trace(triangle.1, triangle.2, into: &grid)
            trace(triangle.2, triangle.0, into: &grid)
        }
        return grid
    }

    private static func fill(_ triangle: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>), into grid: inout Grid) {
        let (a, b, c) = triangle
        let lower = simd_min(a, simd_min(b, c))
        let upper = simd_max(a, simd_max(b, c))

        for y in Int(lower.y.rounded(.down))...Int(upper.y.rounded(.up)) {
            for x in Int(lower.x.rounded(.down))...Int(upper.x.rounded(.up)) {
                let point = SIMD2<Float>(Float(x) + 0.5, Float(y) + 0.5)
                guard contains(triangle, point) else { continue }
                grid[x, y] = true
            }
        }
    }

    private static func contains(_ triangle: (SIMD2<Float>, SIMD2<Float>, SIMD2<Float>), _ point: SIMD2<Float>) -> Bool {
        let (a, b, c) = triangle
        let d1 = cross(b - a, point - a)
        let d2 = cross(c - b, point - b)
        let d3 = cross(a - c, point - c)

        return !((d1 < 0 || d2 < 0 || d3 < 0) && (d1 > 0 || d2 > 0 || d3 > 0))
    }

    private static func cross(_ lhs: SIMD2<Float>, _ rhs: SIMD2<Float>) -> Float {
        lhs.x * rhs.y - lhs.y * rhs.x
    }

    private static func trace(_ from: SIMD2<Float>, _ to: SIMD2<Float>, into grid: inout Grid) {
        let delta = to - from
        let steps = Int(max(abs(delta.x), abs(delta.y)).rounded(.up)) * 2

        for step in 0...max(steps, 1) {
            let point = from + delta * Float(step) / Float(max(steps, 1))
            grid[Int(point.x), Int(point.y)] = true
        }
    }

    // MARK: - Contour tracing

    /// Marching squares: every 2x2 block of cells contributes the segments that
    /// separate its filled corners from its empty ones.
    private static func march(_ grid: Grid) -> [Segment] {
        var segments: [Segment] = []

        for y in 0..<(grid.size - 1) {
            for x in 0..<(grid.size - 1) {
                let code = (grid[x, y] ? 8 : 0)
                    | (grid[x + 1, y] ? 4 : 0)
                    | (grid[x + 1, y + 1] ? 2 : 0)
                    | (grid[x, y + 1] ? 1 : 0)

                let top = Node(2 * x + 1, 2 * y)
                let right = Node(2 * x + 2, 2 * y + 1)
                let bottom = Node(2 * x + 1, 2 * y + 2)
                let left = Node(2 * x, 2 * y + 1)

                switch code {
                case 1, 14: segments.append(Segment(left, bottom))
                case 2, 13: segments.append(Segment(bottom, right))
                case 3, 12: segments.append(Segment(left, right))
                case 4, 11: segments.append(Segment(top, right))
                case 6, 9: segments.append(Segment(top, bottom))
                case 7, 8: segments.append(Segment(left, top))
                case 5: segments.append(Segment(left, top)); segments.append(Segment(bottom, right))
                case 10: segments.append(Segment(top, right)); segments.append(Segment(left, bottom))
                default: break
                }
            }
        }
        return segments
    }

    // Walks the segments end to end into closed loops.
    private static func stitch(_ segments: [Segment]) -> [[Node]] {
        var neighbors: [Node: [Node]] = [:]
        for segment in segments {
            neighbors[segment.a, default: []].append(segment.b)
            neighbors[segment.b, default: []].append(segment.a)
        }

        var walked: Set<Segment> = []
        var contours: [[Node]] = []

        // Both ways from the seed, so a seed halfway along a run still yields one contour.
        for segment in segments where !walked.contains(segment) {
            walked.insert(segment)

            let forward = walk(from: segment.b, neighbors: neighbors, walked: &walked)
            let backward = walk(from: segment.a, neighbors: neighbors, walked: &walked)
            let contour = backward.reversed() + [segment.a, segment.b] + forward

            if contour.count > 3 { contours.append(contour) }
        }
        return contours
    }

    // Follows unwalked segments from the node until the run ends or closes.
    private static func walk(from start: Node, neighbors: [Node: [Node]], walked: inout Set<Segment>) -> [Node] {
        var chain: [Node] = []
        var current = start

        while let next = neighbors[current]?.first(where: { !walked.contains(Segment(current, $0)) }) {
            walked.insert(Segment(current, next))
            chain.append(next)
            current = next
        }
        return chain
    }

    // MARK: - Tidying

    /// Douglas–Peucker: drops the points that sit close enough to the line
    /// between their neighbours to make no difference.
    private static func simplify(_ points: [CGPoint], tolerance: CGFloat) -> [CGPoint] {
        guard points.count > 2, let first = points.first, let last = points.last else { return points }

        var farthest = 0
        var distance: CGFloat = 0
        for index in 1..<(points.count - 1) {
            let candidate = perpendicularDistance(points[index], from: first, to: last)
            guard candidate > distance else { continue }
            farthest = index
            distance = candidate
        }

        guard distance > tolerance else { return [first, last] }

        let head = simplify(Array(points[0...farthest]), tolerance: tolerance)
        let tail = simplify(Array(points[farthest...]), tolerance: tolerance)
        return head.dropLast() + tail
    }

    private static func perpendicularDistance(_ point: CGPoint, from start: CGPoint, to end: CGPoint) -> CGFloat {
        let line = CGPoint(x: end.x - start.x, y: end.y - start.y)
        let length = hypot(line.x, line.y)
        guard length > 0 else { return hypot(point.x - start.x, point.y - start.y) }

        let area = abs(line.x * (start.y - point.y) - (start.x - point.x) * line.y)
        return area / length
    }

    // Discards specks left by stray triangles.
    private static func isVisible(_ contour: [CGPoint]) -> Bool {
        guard contour.count > 3 else { return false }

        let xs = contour.map(\.x)
        let ys = contour.map(\.y)
        let width = (xs.max() ?? 0) - (xs.min() ?? 0)
        let height = (ys.max() ?? 0) - (ys.min() ?? 0)

        return max(width, height) > 0.03
    }
}

// MARK: - Supporting types

nonisolated private struct Grid {
    let size: Int
    private var cells: [Bool]

    init(size: Int) {
        self.size = size
        self.cells = Array(repeating: false, count: size * size)
    }

    subscript(x: Int, y: Int) -> Bool {
        get {
            guard x >= 0, y >= 0, x < size, y < size else { return false }
            return cells[y * size + x]
        }
        set {
            guard x >= 0, y >= 0, x < size, y < size else { return }
            cells[y * size + x] = newValue
        }
    }
}

/// A grid point in half-cell units, so edge midpoints stay whole numbers.
nonisolated private struct Node: Hashable {
    let x: Int
    let y: Int

    init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    var point: CGPoint { CGPoint(x: CGFloat(x), y: CGFloat(y)) }
}

/// An undirected edge: the same two nodes in either order are one segment.
nonisolated private struct Segment: Hashable {
    let a: Node
    let b: Node

    init(_ first: Node, _ second: Node) {
        if (first.y, first.x) <= (second.y, second.x) {
            (a, b) = (first, second)
        } else {
            (a, b) = (second, first)
        }
    }
}
