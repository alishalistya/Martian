//
//  BayerFilterComponent.swift
//  Martian
//
//  Tags the one Bayer filter the four filter chips merge into.
//

import RealityKit

struct BayerFilterComponent: Component {
    // Where the filter is authored to sit, to put it back after it pops up.
    var resting: Transform
}
