//
//  RobotComponent.swift
//  Martian
//
//  Tags a placed robot so it can be found by scene query.
//

import RealityKit

struct RobotComponent: Component {
    // Place the board on the right of the robot, no matter if the user walks
    var viewerRightAxis: SIMD3<Float> = [1, 0, 0]
}
