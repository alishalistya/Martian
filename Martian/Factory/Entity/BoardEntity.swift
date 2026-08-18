//
//  BoardEntity.swift
//  Martian
//
//  Builds the repair board. Geometry only — no per-state appearance.
//

import RealityKit
import UIKit

enum BoardEntity {

    static func make() async -> Entity {
        guard let table = await MartianScene.loadPrim(MartianScene.board) else {
            return makePlaceholder()
        }
        return wrap(table)
    }

    static func makePlaceholder() -> Entity {
        let size = SIMD3<Float>(BoardConfig.width, BoardConfig.thickness, BoardConfig.width * 0.7)
        var material = SimpleMaterial()
        material.color = .init(tint: UIColor.darkGray.withAlphaComponent(0.95))

        let slab = ModelEntity(
            mesh: .generateBox(size: size, cornerRadius: 0.004),
            materials: [material]
        )
        slab.position.y = size.y / 2

        return wrap(slab)
    }

    private static func wrap(_ content: Entity) -> Entity {
        let root = Entity()
        root.name = "RepairBoard"
        root.addChild(content)

        content.scaleToWidth(BoardConfig.width, in: root)
        content.seatOnGround(in: root)

        root.generateCollisionShapes(recursive: true)
        root.components.set(BoardComponent())

        return root
    }
}
