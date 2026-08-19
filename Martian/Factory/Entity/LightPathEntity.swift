//
//  LightPathEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit

struct LightPathEntities {
    let incidentRays: [Entity]
}

/// Builds step 1's incident rays, one over each of the sensor's four LEDs.
enum LightPathEntityFactory {
    private static let rayLength: Float = 0.0045
    private static let raySourceHeight: Float = 0.047
    private static let ledOffsets: [SIMD2<Float>] = [
        SIMD2(-0.005, -0.009),
        SIMD2(-0.005,  0.009),
        SIMD2( 0.005, -0.009),
        SIMD2( 0.005,  0.009)
    ]

    static func make() async -> LightPathEntities {
        let rays = await LightRayAssetFactory.makeIncidentRays(count: ledOffsets.count,
                                                                rayHeight: rayLength)
        var incidentRays: [Entity] = []
        for (ray, offset) in zip(rays, ledOffsets) {
            ray.position = [offset.x, raySourceHeight, offset.y]
            ray.isEnabled = false
            ray.components.set(ExplainStepVisibilityComponent(minStep: 1, maxStep: 1))
            incidentRays.append(ray)
        }

        return LightPathEntities(incidentRays: incidentRays)
    }
}
