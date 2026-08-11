//
//  AssemblyOverlayBoxEntity.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//

import RealityKit
import UIKit

enum AssemblyOverlayBoxEntity {

    static func makePlaceholder() -> Entity {
        let size: SIMD3<Float> = [0.1, 0.1, 0.1]
        let mesh = MeshResource.generateBox(size: size, cornerRadius: 0.01)
        var material = SimpleMaterial()
        material.color = .init(tint: UIColor.systemPurple.withAlphaComponent(0.35))
        material.metallic = 0.0
        material.roughness = 1.0

        let visual = ModelEntity(mesh: mesh, materials: [material])
        visual.generateCollisionShapes(recursive: true)
        visual.position.y = size.y / 2  

        let root = Entity()
        root.name = "AssemblyOverlayBox"
        root.addChild(visual)
        return root
    }

    // MARK: - Future: real asset
    //
    // static func makeFromAsset() async throws -> Entity {
    //     try await ModelEntity(named: "AssemblyOverlayBox")
    //     // Only wrap/offset like above if the asset's own pivot ISN'T already at its base.
    // }
}
