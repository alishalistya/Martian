//
//  ARPlacementSessionComponent.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Session-wide inputs for the placement systems, stored on one world anchor.
//

import ARKit
import RealityKit

struct ARPlacementSessionComponent: Component {
    weak var arView: ARView?

    let readings: ARSceneReadings

    var isCoachingActive: Bool = false

    // False outside the calibration phase.
    var isPlacementEnabled: Bool = true

    // True while How It Works is aiming at a colour, which needs the reticle
    // without the robot-placement rules: any surface will do, wall included.
    var isColorAimingEnabled: Bool = false

    var acceptsAnyAlignment: Bool { isColorAimingEnabled }

    var isRaycastingSuspended: Bool {
        isCoachingActive || !(isPlacementEnabled || isColorAimingEnabled)
    }
}
