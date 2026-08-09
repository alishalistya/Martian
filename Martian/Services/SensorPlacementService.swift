//
//  SensorPlacementService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit

final class SensorPlacementService {
    private var sensorAnchor: AnchorEntity?
    private var lockedRingEntity: ModelEntity?

    func place(color: RGBReading, sensorDistance: Float, at transform: simd_float4x4, in arView: ARView) async throws {
        placeLockedRing(at: transform, in: arView)

        let anchor = AnchorEntity(world: transform)
        let body = try await SensorEntityFactory.make(color: color, sensorDistance: sensorDistance)
        anchor.addChild(body)
        arView.scene.addAnchor(anchor)
        sensorAnchor = anchor
    }

    private func placeLockedRing(at transform: simd_float4x4, in arView: ARView) {
        let ring = ModelEntity(mesh: .generatePlane(width: 0.012, depth: 0.012),
                                materials: [RingMaterialFactory.makeRingMaterial(color: .green)])

        // naikin dikit biar gk ketutup surface
        var t = transform
        t.columns.3 += transform.columns.1 * 0.001
        let anchor = AnchorEntity(world: t)
        anchor.addChild(ring)
        arView.scene.addAnchor(anchor)
        lockedRingEntity = ring
    }

    func showLightPath(reflectedColor: RGBReading, sensorDistance: Float) -> LightPathEntities? {
        guard let anchor = sensorAnchor else { return nil }
        let path = LightPathEntityFactory.make(sensorDistance: sensorDistance, reflectedColor: reflectedColor)
        anchor.addChild(path.incidentRay)
        anchor.addChild(path.readingSpot)
        anchor.addChild(path.reflectedRay)
        return path
    }

    func remove(from arView: ARView) {
        if let anchor = sensorAnchor {
            arView.scene.removeAnchor(anchor)
            sensorAnchor = nil
        }
        lockedRingEntity?.parent?.removeFromParent()
        lockedRingEntity = nil
    }
}
