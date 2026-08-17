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
            return "Move your device to position the marker, then tap anywhere to place the robot."
        case .placed:
            return "Robot placed."
        }
    }
}

nonisolated enum CalibrationConfig {
    // Smallest plane ARKit may report and still count as a usable surface.
    static let minimumPlaneExtent: Float = 0.25
}
