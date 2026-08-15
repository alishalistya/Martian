//
//  Step4StepEntity.swift
//  Martian
//

import RealityKit

enum Step4StageFactory {
    static var groupName = "Step4Components"

    static var targetHeight: Float? = 0.03

    static var groupScale: Float = 1

    static var centreOnTarget = true

    static var centrePosition = SIMD3<Float>(0, 0.02, 0)

    static var positionOffset = SIMD3<Float>.zero

    static var rotationDegrees: SIMD3<Float>? = SIMD3<Float>(180, 0, 0)

    static var removeAssetLights = true

    static var logPlacement = true

    private static var authored: Transform?

    static func clearAuthored() {
        authored = nil
    }

    static func apply(in scene: Entity) {
        guard let group = findDescendant(named: groupName, in: scene),
              let parent = group.parent else { return }

        if removeAssetLights {
            stripLights(from: group)
        }

        let base = authored ?? group.transform
        authored = base
        group.transform = base

        if let degrees = rotationDegrees {
            let radians = degrees * (.pi / 180)
            group.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                              * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                              * simd_quatf(angle: radians.z, axis: [0, 0, 1])
        }

        let raw = group.visualBounds(relativeTo: parent)
        guard raw.extents.y > 0 else { return }

        let scale = targetHeight.map { $0 / raw.extents.y } ?? groupScale
        group.transform.scale = base.scale * scale

        if centreOnTarget {
            let scaled = group.visualBounds(relativeTo: parent)
            group.position += (centrePosition - scaled.center) + positionOffset
        } else {
            group.position += positionOffset
        }

        if logPlacement {
            let final = group.visualBounds(relativeTo: parent)
            print("""
            Step4 placement:
              authored extents \(raw.extents)
              scale \(scale)
              final extents \(final.extents)
              final centre  \(final.center)
            """)
        }
    }

    private static func stripLights(from entity: Entity) {
        entity.components.remove(PointLightComponent.self)
        entity.components.remove(SpotLightComponent.self)
        entity.components.remove(DirectionalLightComponent.self)
        entity.components.remove(ImageBasedLightComponent.self)
        entity.components.remove(ImageBasedLightReceiverComponent.self)
        for child in entity.children { stripLights(from: child) }
    }

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
