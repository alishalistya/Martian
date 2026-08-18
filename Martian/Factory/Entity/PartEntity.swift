//
//  PartEntity.swift
//  Martian
//
//  Builds one scattered part. Geometry only — no per-state appearance.
//

import RealityKit
import UIKit

enum PartEntity {

    /// The part's prim(s), sized to `PartConfig.displaySize`, or a placeholder block.
    /// A kind can name more than one prim — header pins A and B are hunted as
    /// one unit — so every loaded prim goes into a shared content container.
    static func make(_ kind: PartKind) async -> Entity {
        let content = Entity()
        let loaded = await MartianScene.loadPrims(kind.prims)
        for prim in kind.prims {
            guard let entity = loaded[prim] else { continue }
            content.addChild(entity)
        }

        guard !content.children.isEmpty else {
            return makePlaceholder(kind)
        }
        return wrap(content, kind: kind)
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
        content.name = PartComponent.Part.content.rawValue
        root.addChild(content)

        content.scaleToLongestExtent(PartConfig.displaySize, in: root)
        content.centerPivot(in: root)

        // Required for ARView.entity(at:) to return it when the user taps. Run
        // before the glow is added, so the haze is not part of the tap target.
        root.generateCollisionShapes(recursive: true)
        root.components.set(PartComponent(kind: kind))

        if let glow = PartGlowEntity.make(size: PartConfig.displaySize * PartConfig.glowSize) {
            root.addChild(glow)
        }

        return root
    }
}
