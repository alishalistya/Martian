//
//  LightPathEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

struct LightPathEntities {
    let incidentRays: [Entity]
    let readingSpot: ModelEntity
    let reflectedRay: ModelEntity
}

enum LightPathEntityFactory {
    /// Visual length of each incident ray beam.
    static var rayLength: Float = 0.0045

    /// Height of each ray's top (source) point above the reading plane
    /// (y = 0). Set equal to `rayLength` so the beam's bottom just touches
    /// the surface; make it larger to leave a visible gap between the beam
    /// and the surface, or smaller to have the beam start lower / poke
    /// through the surface.
    static var raySourceHeight: Float = 0.047

    /// Local (x, z) offsets around the centered incident-ray position, one
    /// per LED, arranged as a small 2x2 cluster. These are a starting guess
    /// (the actual LED positions can't be read back out of the compiled
    /// sensor .usdz), so nudge each pair directly to line the beams up with
    /// the real LEDs once you can see them live in AR.
    static var ledOffsets: [SIMD2<Float>] = [
        SIMD2(-0.005, -0.009),
        SIMD2(-0.005,  0.009),
        SIMD2( 0.005, -0.009),
        SIMD2( 0.005,  0.009)
    ]

    static func make(sensorDistance: Float, reflectedColor: RGBReading) async -> LightPathEntities {
        let rayH = sensorDistance
        let cy = rayH / 2

        let rays = await LightRayAssetFactory.makeIncidentRays(count: ledOffsets.count, rayHeight: rayLength)
        var incidentRays: [Entity] = []
        for (ray, offset) in zip(rays, ledOffsets) {
            // ray's local origin is anchored at its top (source) edge, so it
            // hangs down toward the reading plane at y = 0.
            ray.position = [offset.x, raySourceHeight, offset.y]
            ray.isEnabled = false
            ray.components.set(ExplainStepVisibilityComponent(minStep: 1))
            incidentRays.append(ray)
        }

        let spot = ModelEntity(mesh: .generatePlane(width: 0.010, depth: 0.010),
                                materials: [RingMaterialFactory.makeSpotMaterial()])
        spot.position = [0, 0.001, 0]
        spot.isEnabled = false
        spot.components.set(ExplainStepVisibilityComponent(minStep: 2))

        let refColor = UIColor(red: CGFloat(reflectedColor.r) / 255,
                                green: CGFloat(reflectedColor.g) / 255,
                                blue: CGFloat(reflectedColor.b) / 255, alpha: 1)
        let reflected = ModelEntity(mesh: .generateBox(size: [0.0015, rayH, 0.0015]),
                                     materials: [UnlitMaterial(color: refColor)])
        reflected.position = [0, cy, 0]
        reflected.isEnabled = false
        reflected.components.set(ExplainStepVisibilityComponent(minStep: 3))

        return LightPathEntities(incidentRays: incidentRays, readingSpot: spot, reflectedRay: reflected)
    }
}
