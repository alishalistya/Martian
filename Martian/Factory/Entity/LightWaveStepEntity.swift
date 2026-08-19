//
//  LightWaveStepEntity.swift
//  Martian
//

import RealityKit
import UIKit

/// Where a step's light beam sits and how tall it stands.
struct LightWaveStage {
    let groupName: String
    let entityName: String
    let beamHeight: Float
    let position: SIMD3<Float>
    let alignsToFilter: Bool
}

/// Places and tints the light beam shared by steps 2 and 3.
enum LightWaveStageFactory {
    private static let stages: [Int: LightWaveStage] = [
        2: LightWaveStage(groupName: "Step2Components",
                          entityName: "LightWave",
                          beamHeight: 0.030,
                          position: SIMD3<Float>(0, 0.020, 0),
                          alignsToFilter: false),
        3: LightWaveStage(groupName: "Step3Components",
                          entityName: "LightWaveRevised",
                          beamHeight: 0.025,
                          position: SIMD3<Float>(0, 0.035, 0),
                          alignsToFilter: true)
    ]

    private static let emissiveIntensity: Float = 5
    private static let arrowEntityName = "Cylinder_001"
    private static let arrowTint: UIColor = .white

    private static let beamSurfaceGap: Float = 0.002
    private static let beamFilterGap: Float = 0.002
    private static let surfaceEntityName = "surfaceSnapshot"

    /// Shows the beam for a step, tinted with the colour the user locked.
    static func apply(forStep step: Int, in scene: Entity, reading: RGBReading? = nil) {
        guard let stage = stages[step],
              let group = scene.findEntity(named: stage.groupName),
              let wave = group.descendant(named: stage.entityName) else { return }

        stripLights(from: wave)

        if let colour = tintColour(for: reading) {
            applyTint(colour, to: wave)
        }

        let before = wave.visualBounds(relativeTo: group).extents.y
        guard before > 0 else { return }

        wave.transform.scale *= (stage.beamHeight / before)
        wave.position = stage.position

        if stage.alignsToFilter {
            alignBeam(wave, in: group)
        }
    }

    /// Stretches the beam to exactly span the gap between the surface and the filter.
    private static func alignBeam(_ wave: Entity, in group: Entity) {
        guard let filter = BayerFilterStepFactory.filterRestBounds,
              let surfaceY = surfaceHeight(in: group) else { return }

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
        guard height > 0 else { return }

        let current = wave.visualBounds(relativeTo: group).extents.y
        guard current > 0 else { return }

        wave.transform.scale *= (height / current)

        let centre = wave.visualBounds(relativeTo: group).center.y
        let delta = (bottom + height / 2) - centre
        wave.setPosition(wave.position(relativeTo: group) + SIMD3<Float>(0, delta, 0),
                          relativeTo: group)
    }

    private static func surfaceHeight(in group: Entity) -> Float? {
        var root = group
        while let parent = root.parent { root = parent }

        guard let surface = root.descendant(named: surfaceEntityName) else { return nil }
        return group.convert(position: .zero, from: surface).y
    }

    /// The reading normalised to its brightest channel, so a dim colour still reads as itself.
    private static func tintColour(for reading: RGBReading?) -> UIColor? {
        guard let reading else { return nil }

        let r = Float(reading.r), g = Float(reading.g), b = Float(reading.b)
        let peak = max(max(r, g), b)
        let divisor = peak > 0 ? peak : 255

        return UIColor(red: CGFloat(r / divisor),
                       green: CGFloat(g / divisor),
                       blue: CGFloat(b / divisor),
                       alpha: 1)
    }

    /// Blender lights ride along in the asset and blow out the AR scene.
    private static func stripLights(from entity: Entity) {
        entity.components.remove(PointLightComponent.self)
        entity.components.remove(SpotLightComponent.self)
        entity.components.remove(DirectionalLightComponent.self)
        entity.components.remove(ImageBasedLightComponent.self)
        entity.components.remove(ImageBasedLightReceiverComponent.self)
        for child in entity.children { stripLights(from: child) }
    }

    /// Paints the beam in the locked colour, leaving the arrow inside it white.
    private static func applyTint(_ colour: UIColor, to root: Entity) {
        func visit(_ entity: Entity, isArrow: Bool) {
            let arrow = isArrow || entity.name == arrowEntityName
            let entityColour = arrow ? arrowTint : colour

            if var model = entity.components[ModelComponent.self] {
                model.materials = model.materials.map { material in
                    guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                    pbr.baseColor = .init(tint: entityColour)
                    pbr.emissiveColor = .init(color: entityColour)
                    pbr.emissiveIntensity = emissiveIntensity
                    pbr.roughness = 1.0
                    pbr.metallic = 0.0
                    pbr.specular = 0.0
                    pbr.clearcoat = 0.0
                    return pbr
                }
                entity.components.set(model)
            }
            for child in entity.children { visit(child, isArrow: arrow) }
        }
        visit(root, isArrow: false)
    }
}
