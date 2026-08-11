//
//  RobotComponent.swift
//  Martian
//
//  Tags a placed robot so it can be found by scene query.
//

import RealityKit

struct RobotComponent: Component {
    /// Height the model was normalized to, in meters.
    var targetHeight: Float = CalibrationConfig.robotTargetHeight
}
