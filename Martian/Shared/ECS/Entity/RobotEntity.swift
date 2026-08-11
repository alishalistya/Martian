//
//  RobotEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
import Robot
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
        root.components.set(RobotComponent())
        return root
    }
    
    static func makeFromAsset() async -> Entity {
        do {
            let scene = try await Entity(named: "Scene", in: robotBundle)
            guard let mesh = scene.findEntity(named: "Robot") else {
                print("RobotEntity: \"Robot\" entity not found in Scene")
                return makePlaceholder()
            }
            mesh.removeFromParent()

            let robot = Entity()
            robot.name = "Robot"
            robot.addChild(mesh)

            normalizeSize(of: robot)
            robot.generateCollisionShapes(recursive: true)
            robot.components.set(RobotComponent())
            return robot
        } catch {
            print("RobotEntity: failed to load Robot scene - \(error.localizedDescription)")
            return makePlaceholder()
        }
    }

    static func loopIdleAnimation(on robot: Entity) {
        guard let (target, idle) = findIdleAnimation(in: robot) else { return }
        target.playAnimation(idle.repeat(duration: .infinity))
    }

    private static func findIdleAnimation(in entity: Entity) -> (Entity, AnimationResource)? {
        if let library = entity.components[AnimationLibraryComponent.self],
           let idle = library.animations["Idle"] {
            return (entity, idle)
        }
        for child in entity.children {
            if let match = findIdleAnimation(in: child) {
                return match
            }
        }
        return nil
    }

    private static func normalizeSize(of robot: Entity) {
        let bounds = robot.visualBounds(relativeTo: robot)
        let height = bounds.extents.y
        guard height > 0 else { return }

        let scaleFactor = CalibrationConfig.robotTargetHeight / height
        robot.scale = SIMD3<Float>(repeating: scaleFactor)
        robot.position.y = -bounds.min.y * scaleFactor
    }
}
