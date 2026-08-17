//
//  ARECSRegistry.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  Everything RealityKit needs to know about, registered at launch.
//

import RealityKit

enum ARECSRegistry {

    // Must run before any scene exists.
    static func registerAll() {
        ARPlacementSessionComponent.registerComponent()
        ReticleComponent.registerComponent()
        RobotComponent.registerComponent()
        BoardComponent.registerComponent()
        PartComponent.registerComponent()
        PartHuntComponent.registerComponent()
        PartCaptureComponent.registerComponent()

        ReticleRaycastSystem.registerSystem()
        ReticleAppearanceSystem.registerSystem()
        PartHuntSystem.registerSystem()
        PartCaptureSystem.registerSystem()
        PartAppearanceSystem.registerSystem()
    }
}
