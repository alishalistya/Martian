//
//  RobotConfig.swift
//  Martian
//
//  Tuning for the placed robot.
//

import Foundation

enum RobotConfig {
    static let targetHeight: Float = 0.2

    // Corrects for the direction the asset is authored facing.
    static let forwardYawOffset: Float = .pi

    // Where the tap-me marker floats, in fractions of the robot's own radius.
    static let tapPromptLift: Float = 0.7
    static let tapPromptSide: Float = 0.5
}
