//
//  RobotVisionConfig.swift
//  Martian
//
//  Tuning for the broken-sensor filters drawn over the robot's point of view.
//

import CoreGraphics

nonisolated enum RobotVisionConfig {
    // Grain, for a sensor reading a room its own lamp is not lighting.
    static let grainOpacity: CGFloat = 0.55
    static let grainContrast: CGFloat = 2.4

    // The 8-bit look: chunky cells, few levels per channel.
    static let pixelSize: CGFloat = 14
    static let posterizeLevels: CGFloat = 6
}
