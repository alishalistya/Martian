//
//  LightWaveStepEntity.swift
//  Martian
//

import RealityKit
internal import UIKit

enum LightWaveTint {
    case authored
    case fixed(UIColor)
    case reflectedReading
}

enum LightWaveStageFactory {
    static var groupName = "Step2Components"
    static var entityName = "LightWave"

    static var beamHeight: Float = 0.035

    static var position = SIMD3<Float>(0, 0.020, 0)

    static var rotationDegrees: SIMD3<Float>?

    static var logPlacement = true

    static var tint: LightWaveTint = .reflectedReading

    static var emissiveIntensity: Float = 5

    static var normaliseTintBrightness = true

    static var arrowEntityName = "Cylinder_001"
    static var arrowTint: UIColor? = .white

    static var removeAssetLights = true

    static var flattenBeamShading = true

    static func apply(in scene: Entity, reading: RGBReading? = nil) {
        guard let group = scene.findEntity(named: groupName),
              let wave = findDescendant(named: entityName, in: group) else { return }

        if removeAssetLights {
            stripLights(from: wave)
        }

        if let colour = tintColour(for: reading) {
            applyTint(colour, to: wave)
        }

        let before = wave.visualBounds(relativeTo: group).extents.y
        guard before > 0 else { return }

        wave.transform.scale *= (beamHeight / before)
        wave.position = position

        if let degrees = rotationDegrees {
            let radians = degrees * (.pi / 180)
            wave.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                             * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                             * simd_quatf(angle: radians.z, axis: [0, 0, 1])
        }

        if logPlacement {
            let after = wave.visualBounds(relativeTo: group).extents
            print("""
            LightWave placement:
              height  \(before) -> \(after.y)   (target \(beamHeight))
              extents \(after)
              position \(wave.position)
            """)
        }
    }

    private static func tintColour(for reading: RGBReading?) -> UIColor? {
        switch tint {
        case .authored:
            return nil
        case .fixed(let colour):
            return colour
        case .reflectedReading:
            guard let reading else { return nil }
            let r = Float(reading.r), g = Float(reading.g), b = Float(reading.b)
            let peak = max(max(r, g), b)
            let divisor = (normaliseTintBrightness && peak > 0) ? peak : 255
            return UIColor(red: CGFloat(r / divisor),
                           green: CGFloat(g / divisor),
                           blue: CGFloat(b / divisor),
                           alpha: 1)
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

    private static func applyTint(_ colour: UIColor, to root: Entity) {
        func visit(_ entity: Entity, isArrow: Bool) {
            let arrow = isArrow || entity.name == arrowEntityName
            let entityColour = arrow ? arrowTint : colour

            if let entityColour, var model = entity.components[ModelComponent.self] {
                model.materials = model.materials.map { material in
                    guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                    pbr.baseColor = .init(tint: entityColour)
                    pbr.emissiveColor = .init(color: entityColour)
                    pbr.emissiveIntensity = emissiveIntensity

                    if flattenBeamShading {
                        pbr.roughness = 1.0
                        pbr.metallic = 0.0
                        pbr.specular = 0.0
                        pbr.clearcoat = 0.0
                    }
                    return pbr
                }
                entity.components.set(model)
            }
            for child in entity.children { visit(child, isArrow: arrow) }
        }
        visit(root, isArrow: false)
    }

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
