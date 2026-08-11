//
//  SurfaceSnapshotEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 10/08/26.
//

import RealityKit

enum SurfaceSnapshotEntity {
    static func make(texture: TextureResource) -> ModelEntity {
        var material = UnlitMaterial()
        material.color = .init(texture: .init(texture))
        let mesh = MeshResource.generatePlane(width: 0.012, depth: 0.012)
        
        let entity = ModelEntity(mesh: mesh, materials: [material])
        entity.name = "surfaceSnapshot"
        entity.position = [0, 0.001, 0]
        
        let back = ModelEntity(mesh: mesh, materials: [material])
        back.transform.rotation = simd_quatf(angle: .pi, axis: [1, 0, 0])
        entity.addChild(back)
        
        return entity
    }
}
