//
//  PartHuntComponent.swift
//  Martian
//
//  Session-wide inputs for the parts hunt, stored on the same world anchor.
//

import ARKit
import RealityKit

struct PartHuntComponent: Component {
    weak var arView: ARView?

    let readings: ARSceneReadings

    // True only for `AssemblyStage.searchingForParts`.
    var isEnabled: Bool = false
}
