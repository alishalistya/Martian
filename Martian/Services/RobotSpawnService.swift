//
//  RobotSpawnService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit

final class RobotSpawnService {
    func spawn(model: RobotModel, at transform: simd_float4x4, in arView: ARView) async throws {
        let anchor = AnchorEntity(world: transform)
        let robot = try await RobotEntityFactory.make(from: model)
        robot.position.y = model.height / 2
        anchor.addChild(robot)
        arView.scene.addAnchor(anchor)
    }
}
