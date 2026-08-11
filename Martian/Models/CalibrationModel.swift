//
//  CalibrationModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import Foundation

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

enum CalibrationConfig {
    static let robotTargetHeight: Float = 0.2
    /// The Robot asset's modeled front isn't RealityKit's default -Z forward,
    /// so `look(at:from:)` alone leaves it facing 90° to the left of the
    /// camera. This corrects the yaw so the model's actual front faces it.
    static let robotForwardYawOffset: Float = .pi / 2
    static let assemblyOverlayOffsetFromRobot: Float = 0.18
    static let minimumPlaneExtent: Float = 0.25
    static let reticleDiameter: Float = 0.12
    static let reticleCenterDotDiameter: Float = 0.02
    static let assemblyOverlayBoxSize: Float = 0.1
    static let reticleRingThickness: Float = 0.004
    static let reticleRingSegments: Int = 64
    static let reticleDashCount: Int = 4
    static let reticleDashLength: Float = 0.024
    static let reticleDashThickness: Float = 0.008
}
