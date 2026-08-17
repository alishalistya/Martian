//
//  HowItWorksModel.swift
//  Martian
//
//  Sub-state within `MissionPhase.howItWorks`.
//

import Foundation

// Aim the reticle at a real colour, lock it, then walk the explanation steps.
enum HowItWorksStage: Int, Comparable {
    case aiming
    case surfaceLocked
    case explaining

    var next: HowItWorksStage? {
        HowItWorksStage(rawValue: rawValue + 1)
    }

    var instruction: String {
        switch self {
        case .aiming:
            return "Point the reticle at a colour, then tap to lock it in."
        case .surfaceLocked:
            return "That is the colour the sensor just read."
        case .explaining:
            return "Here is how the sensor worked it out."
        }
    }

    // True only while the reticle should be tracking a colour to sample.
    var isAiming: Bool { self == .aiming }

    // True once the sensor is in the world and the gestures apply to it.
    var hasSensor: Bool { self != .aiming }

    static func < (lhs: HowItWorksStage, rhs: HowItWorksStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
