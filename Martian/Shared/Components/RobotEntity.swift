//
//  RobotEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit

enum RobotEntityFactory {
    static func make(from model: RobotModel) async throws -> ModelEntity {
        let mesh = MeshResource.generateBox(width: model.width,
                                             height: model.height,
                                             depth: model.depth)
        let material = SimpleMaterial(color: model.color, isMetallic: false)
        let entity = ModelEntity(mesh: mesh, materials: [material])
        entity.generateCollisionShapes(recursive: true)
        entity.name = "robot"
        return entity
    }
}
