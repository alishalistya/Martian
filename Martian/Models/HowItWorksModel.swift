//
//  HowItWorksModel.swift
//  Martian
//
//  Sub-state within `MissionPhase.howItWorks`.
//

import Foundation

// Aim the reticle at a real colour, lock it, then walk the explanation steps.
enum HowItWorksStage {
    case aiming
    case surfaceLocked
    case explaining

    // True only while the reticle should be tracking a colour to sample.
    var isAiming: Bool { self == .aiming }
}
