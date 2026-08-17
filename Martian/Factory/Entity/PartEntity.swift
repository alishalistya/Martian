//
//  PartEntity.swift
//  Martian
//
//  Builds one scattered part. Geometry only — no per-state appearance.
//

import RealityKit
import UIKit

enum PartEntity {

    /// The part's prim, sized to `PartConfig.displaySize`, or a placeholder block.
    static func make(_ kind: PartKind) async -> Entity {
        guard let prim = await MartianScene.loadPrim(kind.prim) else {
            return makePlaceholder(kind)
        }
        return wrap(prim, kind: kind)
    }

    static func makePlaceholder(_ kind: PartKind) -> Entity {
        var material = SimpleMaterial()
        material.color = .init(tint: UIColor.systemTeal.withAlphaComponent(0.9))

        let block = ModelEntity(
            mesh: .generateBox(size: PartConfig.displaySize, cornerRadius: 0.008),
            materials: [material]
        )
        return wrap(block, kind: kind)
    }

    /// Wraps the content in a root at identity, normalising the child instead.
    private static func wrap(_ content: Entity, kind: PartKind) -> Entity {
        let root = Entity()
        root.name = "Part-\(kind.rawValue)"
        root.addChild(content)

        content.scaleToLongestExtent(PartConfig.displaySize, in: root)
        content.centerPivot(in: root)

        // Required for ARView.entity(at:) to return it when the user taps.
        root.generateCollisionShapes(recursive: true)
        root.components.set(PartComponent(kind: kind))

        return root
    }
}
