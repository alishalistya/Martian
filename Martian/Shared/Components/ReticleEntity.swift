//
//  ReticleEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

enum ReticleEntityFactory {
    static func make(width: Float, depth: Float) -> ModelEntity {
        let mesh = MeshResource.generatePlane(width: width, depth: depth,
                                               cornerRadius: min(width, depth) / 2)
        let material = UnlitMaterial(color: .white.withAlphaComponent(0.6))
        let entity = ModelEntity(mesh: mesh, materials: [material])
        entity.name = "reticle"
        entity.isEnabled = false
        return entity
    }
}
