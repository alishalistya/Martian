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
        TapPromptComponent.registerComponent()
        PartHuntComponent.registerComponent()
        PartCaptureComponent.registerComponent()
        AssembledPartComponent.registerComponent()
        BayerFilterComponent.registerComponent()
        BoardHintComponent.registerComponent()
        ExplainStepComponent.registerComponent()
        ExplainStepVisibilityComponent.registerComponent()
        RotatableComponent.registerComponent()
        ZoomableComponent.registerComponent()

        ReticleRaycastSystem.registerSystem()
        ReticleAppearanceSystem.registerSystem()
        PartHuntSystem.registerSystem()
        PartCaptureSystem.registerSystem()
        PartAppearanceSystem.registerSystem()
        TapPromptSystem.registerSystem()
        BoardHintSystem.registerSystem()
        ColorSampleSystem.registerSystem()
        ZoomSystem.registerSystem()
        RotationSystem.registerSystem()
        ExplainStepVisibilitySystem.registerSystem()
    }
}
