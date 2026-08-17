//
//  CalibrationModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import Foundation

// Sub-state within `MissionPhase.calibration`, derived from the scene.
enum CalibrationPhase: Equatable {
    case initializing
    case searchingForSurface
    case aiming
    case placed

    var instruction: String {
        switch self {
        case .initializing:
            return "Starting camera…"
        case .searchingForSurface:
            return "Move your device slowly to scan the floor or a flat surface."
        case .aiming:
            return "Find a flat surface and tap to place the robot"
        case .placed:
            return "Robot placed."
        }
    }
}

// What the robot says once it has landed, one card per page.
enum GreetingScript {
    static let pages: [String] = [
        """
        Hey there, Martian! Nice to meet you!
        I just crash-landed here after my spaceship hit an asteroid.
        """,
        """
        But something's wrong... I suddenly can't see colors anymore!
        Tap me to see what I see!
        """
    ]
}

nonisolated enum CalibrationConfig {
    // Smallest plane ARKit may report and still count as a usable surface.
    static let minimumPlaneExtent: Float = 0.25
}
