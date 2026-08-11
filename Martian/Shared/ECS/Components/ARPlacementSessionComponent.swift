//
//  ARPlacementSessionComponent.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Session-wide inputs for the placement systems, stored on a single entity.
//

import ARKit
import RealityKit

struct ARPlacementSessionComponent: Component {
    weak var arView: ARView?

    let state: PlacementState

    /// For Coaching Section
    var isCoachingActive: Bool = false

    /// Turned off once the robot is placed; the reticle has nothing left to aim.
    var isPlacementEnabled: Bool = true

    var isRaycastingSuspended: Bool {
        isCoachingActive || !isPlacementEnabled
    }
}
