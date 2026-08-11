//
//  RobotEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
import UIKit

enum RobotEntity {
    static func makePlaceholder() -> Entity {
        let size: SIMD3<Float> = [0.15, 0.25, 0.15]
        let mesh = MeshResource.generateBox(size: size, cornerRadius: 0.01)
        var material = SimpleMaterial()
        material.color = .init(tint: UIColor.systemBlue.withAlphaComponent(0.85))

        let visual = ModelEntity(mesh: mesh, materials: [material])
        visual.generateCollisionShapes(recursive: true)
        visual.position.y = size.y / 2

        let root = Entity()
        root.name = "RobotPlaceholder"
        root.addChild(visual)
        return root
    }

    static func makeFromAsset() async -> Entity {
        do {
            let robot = try await ModelEntity(named: "Robot")
            robot.name = "Robot"
            normalizeSize(of: robot)
            robot.generateCollisionShapes(recursive: true)
            return robot
        } catch {
            print("RobotEntity: failed to load Robot.usdz - \(error.localizedDescription)")
            return makePlaceholder()
        }
    }

    private static func normalizeSize(of robot: ModelEntity) {
        let bounds = robot.visualBounds(relativeTo: robot)
        let height = bounds.extents.y
        guard height > 0 else { return }

        let scaleFactor = CalibrationConfig.robotTargetHeight / height
        robot.scale = SIMD3<Float>(repeating: scaleFactor)
        robot.position.y = -bounds.min.y * scaleFactor
    }
}
