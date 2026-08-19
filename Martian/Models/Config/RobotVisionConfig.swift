//
//  RobotVisionConfig.swift
//  Martian
//
//  Tuning for the broken-sensor filters drawn over the robot's point of view.
//

import CoreGraphics

nonisolated enum RobotVisionConfig {
    // Grain Filter
    static let grainOpacity: CGFloat = 0.55
    static let grainContrast: CGFloat = 2.4

    // The 8-bit Filter
    static let pixelSize: CGFloat = 14
    static let posterizeLevels: CGFloat = 6

    // The Clear Filter, in stops taken off the picture while it is missing
    static let dimExposure: CGFloat = -1.2
}
