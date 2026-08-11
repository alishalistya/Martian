//
//  ZoomableComponent.swift
//  Martian
//

import RealityKit

struct ZoomableComponent: RealityKit.Component {
    var scale: Float = 1
    let gain: Float
    var isAnimating: Bool = false

    init(scale: Float = 1, gain: Float = 2.2) {
        self.scale = scale
        self.gain = gain
    }
}
