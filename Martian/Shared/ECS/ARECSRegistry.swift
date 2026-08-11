//
//  ARECSRegistry.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  One place to register everything RealityKit needs to know about at launch.
//

import RealityKit

enum ARECSRegistry {
    static func registerAll() {
        ARPlacementSessionComponent.registerComponent()
        ReticleComponent.registerComponent()
        RobotComponent.registerComponent()

        ReticleRaycastSystem.registerSystem()
        ReticleAppearanceSystem.registerSystem()
    }
}
