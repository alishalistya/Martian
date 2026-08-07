//
//  LightPathEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

struct LightPathEntities {
    let incidentRay: ModelEntity
    let readingSpot: ModelEntity
    let reflectedRay: ModelEntity
}

enum LightPathEntityFactory {
    static func make(sensorDistance: Float, reflectedColor: RGBReading) -> LightPathEntities {
        let rayTop = sensorDistance - 0.012
        let rayH = rayTop
        let cy = rayTop / 2

        let incident = ModelEntity(mesh: .generateBox(size: [0.003, rayH, 0.003]),
                                    materials: [UnlitMaterial(color: .yellow)])
        incident.position = [-0.012, cy, 0]
        incident.isEnabled = false

        let spot = ModelEntity(mesh: .generatePlane(width: 0.022, depth: 0.022),
                                materials: [RingMaterialFactory.makeSpotMaterial()])
        spot.position = [0, 0.001, 0]
        spot.isEnabled = false

        let refColor = UIColor(red: CGFloat(reflectedColor.r) / 255,
                                green: CGFloat(reflectedColor.g) / 255,
                                blue: CGFloat(reflectedColor.b) / 255, alpha: 1)
        let reflected = ModelEntity(mesh: .generateBox(size: [0.003, rayH, 0.003]),
                                     materials: [UnlitMaterial(color: refColor)])
        reflected.position = [0.012, cy, 0]
        reflected.isEnabled = false

        return LightPathEntities(incidentRay: incident, readingSpot: spot, reflectedRay: reflected)
    }
}
