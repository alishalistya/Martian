//
//  PartCaptureComponent.swift
//  Martian
//
//  Session-wide inputs for capturing one part, stored on the same world anchor.
//

import ARKit
import RealityKit

struct PartCaptureComponent: Component {
    weak var arView: ARView?

    let readings: ARSceneReadings

    // The part the user tapped; nil whenever nothing is being captured.
    weak var target: Entity?

    // How long the part has stayed matched, as a fraction of `PartConfig.captureDwell`.
    var progress: Float = 0
}
