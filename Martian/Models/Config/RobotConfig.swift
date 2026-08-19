//
//  RobotConfig.swift
//  Martian
//
//  Tuning for the placed robot.
//

import Foundation

enum RobotConfig {
    static let targetHeight: Float = 0.2

    static let forwardYawOffset: Float = .pi

    static let tapPromptLift: Float = 0.7
    static let tapPromptSide: Float = 0.5

    // MARK: - Attaching the sensor

    /// How long the assemble animation runs, when the clip's own duration
    /// cannot be read.
    static let assembleAnimationDuration: TimeInterval = 7

    /// Where the robot glides to for that animation: in front of the camera,
    /// a little below eye level, so it is on screen wherever the user is facing.
    static let attachFocusDistance: Float = 0.6
    static let attachFocusHeightDrop: Float = 0.35
    static let attachFocusDuration: TimeInterval = 1
}
