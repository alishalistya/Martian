//
//  WorldGeometry.swift
//  Martian
//
//  Flat-ground math shared by the placement code and the hunt system.
//

import RealityKit
import simd

enum WorldGeometry {

    // Direction between two world points, flattened to the ground; nil if they coincide.
    static func horizontalDirection(from origin: SIMD3<Float>, to target: SIMD3<Float>) -> SIMD3<Float>? {
        let delta = SIMD3<Float>(target.x - origin.x, 0, target.z - origin.z)
        guard simd_length(delta) > .ulpOfOne else { return nil }
        return simd_normalize(delta)
    }

    // The axis to the right of someone facing this direction.
    static func rightAxis(facing direction: SIMD3<Float>) -> SIMD3<Float> {
        simd_normalize(simd_cross([0, 1, 0], direction))
    }

    // A rotation about Y that faces this direction.
    static func yawRotation(towards direction: SIMD3<Float>) -> simd_quatf {
        simd_quatf(angle: atan2(-direction.z, direction.x), axis: [0, 1, 0])
    }

    // The +Y axis of a surface transform — the way that surface faces.
    static func surfaceNormal(of transform: simd_float4x4) -> SIMD3<Float> {
        let axis = SIMD3<Float>(transform.columns.1.x, transform.columns.1.y, transform.columns.1.z)
        guard simd_length(axis) > .ulpOfOne else { return [0, 1, 0] }
        return simd_normalize(axis)
    }

    // True when a surface faces sideways rather than up or down.
    static func isVertical(_ normal: SIMD3<Float>) -> Bool {
        abs(normal.y) < verticalNormalLimit
    }

    /// Lays a flat, XZ-plane marker against a surface with its local +Z pointing
    /// world-up; nil when the surface has no upward direction to point along.
    static func uprightRotation(onSurfaceWith normal: SIMD3<Float>) -> simd_quatf? {
        let up = SIMD3<Float>(0, 1, 0)
        let projected = up - normal * simd_dot(up, normal)
        guard simd_length(projected) > .ulpOfOne else { return nil }

        let zAxis = simd_normalize(projected)
        let xAxis = simd_normalize(simd_cross(normal, zAxis))
        return simd_quatf(simd_float3x3(xAxis, normal, zAxis))
    }

    // Anything less upright than this reads as a wall.
    private static let verticalNormalLimit: Float = 0.5
}

extension Transform {

    // Where this transform points, flattened; nil when it looks straight up or down.
    var horizontalForward: SIMD3<Float>? {
        let heading = SIMD3<Float>(-matrix.columns.2.x, 0, -matrix.columns.2.z)
        guard simd_length(heading) > .ulpOfOne else { return nil }
        return simd_normalize(heading)
    }

    // Signed angle from where this transform faces to a world point; positive is to the left.
    func yawDelta(to target: SIMD3<Float>) -> Float {
        guard let forward = horizontalForward,
              let toTarget = WorldGeometry.horizontalDirection(from: translation, to: target)
        else { return 0 }

        return atan2(forward.z * toTarget.x - forward.x * toTarget.z, simd_dot(forward, toTarget))
    }

    // True when a world point sits in front of this transform.
    func hasInFront(_ target: SIMD3<Float>) -> Bool {
        (matrix.inverse * SIMD4<Float>(target, 1)).z < 0
    }
}
