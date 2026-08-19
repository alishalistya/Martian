//
//  HowItWorksModel.swift
//  Martian
//
//  Sub-state within `MissionPhase.howItWorks`.
//

import Foundation

enum HowItWorksStage {
    case aiming
    case surfaceLocked
    case explaining
    case attaching

    var isAiming: Bool { self == .aiming }
}
