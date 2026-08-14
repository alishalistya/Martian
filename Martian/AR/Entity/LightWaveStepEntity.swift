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

struct LightWaveStage {
    var groupName: String
    var entityName: String
    var beamHeight: Float
    var position: SIMD3<Float>
    var rotationDegrees: SIMD3<Float>?

    var alignsToFilter: Bool = false
}

enum LightWaveStageFactory {
    static var stages: [Int: LightWaveStage] = [
        2: LightWaveStage(groupName: "Step2Components",
                          entityName: "LightWave",
                          beamHeight: 0.030,
                          position: SIMD3<Float>(0, 0.020, 0)),
        3: LightWaveStage(groupName: "Step3Components",
                          entityName: "LightWaveRevised",
                          beamHeight: 0.025,
                          position: SIMD3<Float>(0, 0.035, 0),
                          alignsToFilter: true)
    ]

    static var logPlacement = true

    static var tint: LightWaveTint = .reflectedReading

    static var emissiveIntensity: Float = 5

    static var normaliseTintBrightness = true

    static var arrowEntityName = "Cylinder_001"
    static var arrowTint: UIColor? = .white

    static var removeAssetLights = true

    static var flattenBeamShading = true

    static var alignBeamToFilter = true

    static var beamSurfaceGap: Float = 0.002
    static var beamFilterGap: Float = 0.002

    static var surfaceEntityName = "surfaceSnapshot"

    static func apply(forStep step: Int, in scene: Entity, reading: RGBReading? = nil) {
        guard let stage = stages[step],
              let group = scene.findEntity(named: stage.groupName),
              let wave = findDescendant(named: stage.entityName, in: group) else { return }

        if removeAssetLights {
            stripLights(from: wave)
        }

        if let colour = tintColour(for: reading) {
            applyTint(colour, to: wave)
        }

        let before = wave.visualBounds(relativeTo: group).extents.y
        guard before > 0 else { return }

        wave.transform.scale *= (stage.beamHeight / before)
        wave.position = stage.position

        if let degrees = stage.rotationDegrees {
            let radians = degrees * (.pi / 180)
            wave.orientation = simd_quatf(angle: radians.x, axis: [1, 0, 0])
                             * simd_quatf(angle: radians.y, axis: [0, 1, 0])
                             * simd_quatf(angle: radians.z, axis: [0, 0, 1])
        }

        let aligned = stage.alignsToFilter && alignBeam(wave, in: group)

        if logPlacement {
            let after = wave.visualBounds(relativeTo: group).extents
            print("""
            LightWave placement (step \(step), \(stage.entityName)):
              height  \(before) -> \(after.y)   (target \(stage.beamHeight))
              extents \(after)
              position \(wave.position)
              aligned \(aligned)
            """)
        }
    }

    @discardableResult
    private static func alignBeam(_ wave: Entity, in group: Entity) -> Bool {
        guard alignBeamToFilter,
              let filter = BayerFilterStepFactory.filterRestBounds,
              let surfaceY = surfaceHeight(in: group) else { return false }

        let bottom: Float
        let top: Float
        if surfaceY > filter.max.y {
            bottom = filter.max.y + beamFilterGap
            top = surfaceY - beamSurfaceGap
        } else {
            bottom = surfaceY + beamSurfaceGap
            top = filter.min.y - beamFilterGap
        }

        let height = top - bottom
        guard height > 0 else {
            if logPlacement {
                print("""
                LightWave align skipped: no room
                  surface Y     = \(surfaceY)
                  filter bounds = \(filter.min.y) ... \(filter.max.y)
                """)
            }
            return false
        }

        let current = wave.visualBounds(relativeTo: group).extents.y
        guard current > 0 else { return false }

        wave.transform.scale *= (height / current)

        let centre = wave.visualBounds(relativeTo: group).center.y
        let delta = (bottom + height / 2) - centre
        wave.setPosition(wave.position(relativeTo: group) + SIMD3<Float>(0, delta, 0),
                          relativeTo: group)

        return true
    }

    private static func surfaceHeight(in group: Entity) -> Float? {
        var root = group
        while let parent = root.parent { root = parent }

        guard let surface = findDescendant(named: surfaceEntityName, in: root) else { return nil }
        return group.convert(position: .zero, from: surface).y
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
