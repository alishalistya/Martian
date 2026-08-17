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
}
