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
        let rayH = sensorDistance
        let cy = rayH / 2
        let rayOffset: Float = SensorEntityFactory.lensDiameter / 2 + 0.002

        let incident = ModelEntity(mesh: .generateBox(size: [0.0015, rayH, 0.0015]),
                                    materials: [UnlitMaterial(color: .yellow)])
        incident.position = [-rayOffset, cy, 0]
        incident.isEnabled = false

        let spot = ModelEntity(mesh: .generatePlane(width: 0.010, depth: 0.010),
                                materials: [RingMaterialFactory.makeSpotMaterial()])
        spot.position = [0, 0.001, 0]
        spot.isEnabled = false

        let refColor = UIColor(red: CGFloat(reflectedColor.r) / 255,
                                green: CGFloat(reflectedColor.g) / 255,
                                blue: CGFloat(reflectedColor.b) / 255, alpha: 1)
        let reflected = ModelEntity(mesh: .generateBox(size: [0.0015, rayH, 0.0015]),
                                     materials: [UnlitMaterial(color: refColor)])
        reflected.position = [rayOffset, cy, 0]
        reflected.isEnabled = false

        return LightPathEntities(incidentRay: incident, readingSpot: spot, reflectedRay: reflected)
    }
}
