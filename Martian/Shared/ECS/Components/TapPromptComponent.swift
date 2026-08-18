//
//  TapPromptComponent.swift
//  Martian
//
//  Marks an entity that a pulsing marker should sit beside, inviting a tap.
//

import RealityKit

struct TapPromptComponent: Component {
    // Only the gate that owns the moment turns this on.
    var isEnabled: Bool = false

    // Where the marker floats, as fractions of the entity's own radius:
    // up from its middle, and out towards the viewer's right.
    var lift: Float = 0.7
    var side: Float = 0.9
}
