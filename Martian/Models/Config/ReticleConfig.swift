//
//  ReticleConfig.swift
//  Martian
//
//  Geometry of the placement marker.
//

import CoreGraphics
import Foundation

enum ReticleConfig {
    static let diameter: Float = 0.12
    static let centerDotDiameter: Float = 0.02
    static let ringThickness: Float = 0.004
    static let ringSegments: Int = 64
    static let dashCount: Int = 4
    static let dashLength: Float = 0.024
    static let dashThickness: Float = 0.008
    static let colorAimingScale: Float = 0.25

    // Extra opacity for the marker while it sits on a wall.
    static let verticalOpacityBoost: CGFloat = 0.15
}
