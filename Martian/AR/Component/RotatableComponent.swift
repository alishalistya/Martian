//
//  RotatableComponent.swift
//  Martian
//

import RealityKit

struct RotatableComponent: RealityKit.Component {
    // simd_quatf() zero-fills its storage to (0,0,0,0), NOT the identity quaternion
    // (0,0,0,1) — using it as a default silently makes every subsequent rotation
    // multiply out to zero. Must seed with the actual identity quaternion.
    var rotation: simd_quatf = simd_quatf(vector: [0, 0, 0, 1])
}
