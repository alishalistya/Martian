//
//  LightRayAssetEntity.swift
//  Martian
//
//  Loads the "Step 1: Shine the Light" 3D asset (a light-ray cone with a real
//  RealityKit spotlight) authored in Reality Composer Pro as part of the
//  HowITWorks package — BayerFilterAnimation.usda, under
//  Root/Step1Components/LightRay.
//
//  Once RCP compiles the Cone into a MeshResource its raw radius/height
//  attributes are baked, tessellated geometry - there's no live ".radius"
//  property left to mutate at runtime. `targetDiameter` below is the
//  practical code-side equivalent: it's applied as non-uniform scale on top
//  of whatever RCP authored, which gets you the same visual result as
//  editing the cone's radius, without touching the .usda.
//
//  Components (SpotLightComponent, etc.) are NOT baked - they're live Swift
//  structs on the loaded entity, so their fields (color, intensity, angles)
//  are directly settable here, same as if you'd typed them into RCP's
//  Attributes inspector.
//

import RealityKit
import HowITWorks
internal import UIKit

enum LightRayAssetError: Error {
    case missingLightRay
}

enum LightRayAssetFactory {
    // MARK: - Tunable overrides (edit these directly, no RCP needed)

    /// Final rendered diameter of the beam (code-side equivalent of the
    /// cone's "radius" - see note above on why this is scale, not a raw
    /// mesh edit).
    static var targetDiameter: Float = 0.005

    /// Overrides applied on top of whatever RCP authored for the SpotLight
    /// component. Angle overrides are optional - leave `nil` to keep RCP's
    /// authored value.
    static var lightColor: UIColor = .white
    static var lightIntensityScale: Float = 0.01 // RCP authored 3570 - a room-scale value, too bright at AR distance
    static var lightInnerAngleDegrees: Float?
    static var lightOuterAngleDegrees: Float?

    /// Optional tint override for the beam's own material (leave `nil` to
    /// keep whatever RCP authored). Only takes effect if the compiled
    /// material is a `PhysicallyBasedMaterial` (what RCP's UsdPreviewSurface
    /// materials typically compile to) - if RCP used a different material
    /// type this is silently skipped.
    static var beamTintColor: UIColor?

    private static let sceneName = "BayerFilterAnimation"
    private static let step1ComponentsName = "Step1Components"
    private static let lightRayName = "LightRay"

    // MARK: - Entity creation

    /// Loads the Step1 light-ray asset **once** and returns `count`
    /// independent clones of it (each with its own SpotLight, so all `count`
    /// beams actually cast light), sized `rayHeight` tall / `targetDiameter`
    /// wide, with the overrides above applied. Cloning from a single load
    /// avoids paying for the (fairly heavy) BayerFilterAnimation scene load
    /// once per beam.
    ///
    /// Each returned entity's local origin is anchored at the beam's *top*
    /// edge (the light source / sensor side), so it hangs down to the
    /// reading plane at y = 0 - callers position each with
    /// `.position = [x, rayHeight, z]`. Falls back to plain boxes (the
    /// previous behavior) if the asset can't be loaded, so the explain flow
    /// never breaks.
    static func makeIncidentRays(count: Int, rayHeight: Float) async -> [Entity] {
        guard count > 0 else { return [] }
        do {
            let scene = try await Entity(named: sceneName, in: howITWorksBundle)

            // The rest of BayerFilterAnimation.usda (bayer filter grid, its
            // own sensor housing, Step2-4, etc.) belongs to other steps that
            // aren't wired up yet - keep them out of the hierarchy we show.
            for child in scene.children where child.name != step1ComponentsName {
                child.isEnabled = false
            }

            guard let template = scene.findEntity(named: lightRayName) else {
                throw LightRayAssetError.missingLightRay
            }

            let rawBounds = template.visualBounds(relativeTo: nil)
            template.removeFromParent()

            // The authored cone is a wide flare (radius 0.3 vs height 0.2 -
            // wider than tall), so scaling by height alone would blow the
            // diameter up to several centimeters. Scale height and diameter
            // independently.
            let rawHeight = max(rawBounds.extents.y, 0.0001)
            let rawDiameter = max(max(rawBounds.extents.x, rawBounds.extents.z), 0.0001)
            template.scale = SIMD3(targetDiameter / rawDiameter,
                                    rayHeight / rawHeight,
                                    targetDiameter / rawDiameter)

            if var spot = template.components[SpotLightComponent.self] {
                spot.color = lightColor
                spot.intensity *= lightIntensityScale
                if let inner = lightInnerAngleDegrees { spot.innerAngleInDegrees = inner }
                if let outer = lightOuterAngleDegrees { spot.outerAngleInDegrees = outer }
                template.components[SpotLightComponent.self] = spot
            }

            if let tint = beamTintColor, var model = template.components[ModelComponent.self] {
                model.materials = model.materials.map { material in
                    guard var pbr = material as? PhysicallyBasedMaterial else { return material }
                    pbr.baseColor = .init(tint: tint)
                    return pbr
                }
                template.components[ModelComponent.self] = model
            }

            return (0..<count).map { _ in topAnchoredContainer(wrapping: template.clone(recursive: true)) }
        } catch {
            print("LightRayAssetFactory: falling back to procedural rays - \(error)")
            return (0..<count).map { _ in
                let box = ModelEntity(mesh: .generateBox(size: [0.0015, rayHeight, 0.0015]),
                                       materials: [UnlitMaterial(color: .yellow)])
                return topAnchoredContainer(wrapping: box)
            }
        }
    }

    /// Wraps `entity` in a plain parent whose local origin is the entity's
    /// own top edge (regardless of whatever pivot the mesh was authored
    /// with), so it hangs downward from a fixed, known point.
    private static func topAnchoredContainer(wrapping entity: Entity) -> Entity {
        let container = Entity()
        container.addChild(entity)

        let bounds = entity.visualBounds(relativeTo: container)
        let topOffset = SIMD3<Float>(bounds.center.x,
                                      bounds.center.y + bounds.extents.y / 2,
                                      bounds.center.z)
        entity.position -= topOffset

        return container
    }

    /// Plays a short "shine in" grow animation: the ray extends downward
    /// from its fixed top (source) point instead of just popping into view.
    /// `delay` lets callers stagger several rays so they don't all snap on
    /// in perfect unison. Only call this after `rayContainer` has been added
    /// to a live scene (e.g. after `addChild`) - RealityKit only advances
    /// animations for entities that are part of an active `Scene`.
    static func playShineIn(_ rayContainer: Entity, duration: TimeInterval = 0.6, delay: TimeInterval = 0) {
        let fullScaleY = rayContainer.transform.scale.y

        var start = rayContainer.transform
        start.scale.y = max(fullScaleY * 0.02, 0.0001)
        rayContainer.transform = start

        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak rayContainer] in
            guard let rayContainer else { return }
            var end = rayContainer.transform
            end.scale.y = fullScaleY
            rayContainer.move(to: end, relativeTo: rayContainer.parent, duration: duration, timingFunction: .easeOut)
        }
    }

    /// Same "shine in" grow motion as `playShineIn`, but looping forever:
    /// the beam grows from its fixed top (source) point to full length,
    /// snaps back to collapsed, and grows again, indefinitely. `delay`
    /// staggers the start of each ray's loop so all 4 don't pulse in
    /// perfect unison. Only call this after `rayContainer` has been added to
    /// a live scene - RealityKit only advances animations for entities that
    /// are part of an active `Scene`.
    static func playShineInLoop(_ rayContainer: Entity, duration: TimeInterval = 3.0, delay: TimeInterval = 0) {
        let fullScaleY = rayContainer.transform.scale.y

        var shrunk = rayContainer.transform
        shrunk.scale.y = max(fullScaleY * 0.02, 0.0001)
        rayContainer.transform = shrunk

        var grown = rayContainer.transform
        grown.scale.y = fullScaleY

        let growAnimation = FromToByAnimation(from: shrunk, to: grown, duration: duration,
                                               timing: .easeOut, bindTarget: .transform)

        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak rayContainer] in
            guard let rayContainer else { return }
            guard let resource = try? AnimationResource.generate(with: growAnimation) else { return }
            rayContainer.playAnimation(resource.repeat(duration: .infinity))
        }
    }
}
