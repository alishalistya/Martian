//
//  ReticleComponent.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Tags the placement marker and holds its current validity.
//

import RealityKit

struct ReticleComponent: Component {

    // Reticle Entity consist of 3 parts
    enum Part: String {
        case ring = "ReticleRing"
        case dash = "ReticleDash"
        case dot = "ReticleDot"
    }

    var isPlacementAllowed: Bool = true

    // Check if it can be applied on the surface
    var appliedPlacementAllowed: Bool?

    // True only while a reticle that accepts walls is sitting on one.
    var isOnVerticalSurface: Bool = false

    var appliedVerticalSurface: Bool?
}
