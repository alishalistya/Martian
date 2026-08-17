//
//  RotatableComponent.swift
//  Martian
//

import RealityKit

struct RotatableComponent: RealityKit.Component {
    var rotation: simd_quatf = simd_quatf(vector: [0, 0, 0, 1])
}
