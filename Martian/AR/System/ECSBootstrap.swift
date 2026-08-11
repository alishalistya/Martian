//
//  ECSBootstrap.swift
//  Martian
//

import RealityKit

enum ECSBootstrap {
    private static var didRegister = false

    static func registerAll() {
        guard !didRegister else { return }
        didRegister = true

        ZoomSystem.registerSystem()
        RotationSystem.registerSystem()
        ExplainStepVisibilitySystem.registerSystem()
        SurfaceTrackingSystem.registerSystem()
    }
}
