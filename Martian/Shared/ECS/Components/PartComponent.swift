//
//  PartComponent.swift
//  Martian
//
//  Tags a scattered part so it can be found by scene query and hit-tested.
//

import RealityKit

struct PartComponent: Component {

    // The child names the factory and the systems share, so neither imports the
    // other. `content` is the geometry alone — the glow must stay out of it, or
    // the capture match measures the haze instead of the part.
    enum Part: String {
        case content = "PartContent"
        case glow = "PartGlow"
    }

    let kind: PartKind

    // Where the part sits before the idle bob offsets it.
    var baseHeight: Float = 0

    // True while the user has the part near the centre of the screen.
    var isHighlighted: Bool = false

    var appliedHighlighted: Bool?

    var bobPhase: Float = 0
}
