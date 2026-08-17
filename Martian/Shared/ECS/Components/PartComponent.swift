//
//  PartComponent.swift
//  Martian
//
//  Tags a scattered part so it can be found by scene query and hit-tested.
//

import RealityKit

struct PartComponent: Component {
    let kind: PartKind

    // Where the part sits before the idle bob offsets it.
    var baseHeight: Float = 0

    // True while the user has the part near the centre of the screen.
    var isHighlighted: Bool = false

    var appliedHighlighted: Bool?

    var bobPhase: Float = 0
}
