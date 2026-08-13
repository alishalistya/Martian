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

enum LightPathEntityFactory {
    static var rayLength: Float = 0.0045
    static var raySourceHeight: Float = 0.047
    static var ledOffsets: [SIMD2<Float>] = [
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
