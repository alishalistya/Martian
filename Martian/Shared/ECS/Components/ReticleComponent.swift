//
//  ReticleComponent.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Tags the placement marker and holds its current validity.
//

import RealityKit

struct ReticleComponent: Component {
    var isPlacementAllowed: Bool = true
    var appliedPlacementAllowed: Bool?
}
