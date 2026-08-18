//
//  BoardHintComponent.swift
//  Martian
//
//  Session-wide inputs for the "Assemble Here!" hint, stored on the same world anchor.
//

import ARKit
import RealityKit

struct BoardHintComponent: Component {
    weak var arView: ARView?

    let readings: ARSceneReadings

    // The board's own assembly anchor, tracked once the board lands.
    weak var target: Entity?

    // True only while there is a part to drag and none has landed yet.
    var isEnabled: Bool = false
}
