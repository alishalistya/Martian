//
//  SensorEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

enum SensorEntityFactory {
    static let bodySize: SIMD3<Float> = [0.032, 0.020, 0.024]
    static let lensDiameter: Float = 0.010
    static let lensDrop: Float = bodySize.y / 2
    
    static func make(color: RGBReading, sensorDistance: Float) -> ModelEntity {
        let bodyMesh = MeshResource.generateBox(
            size: bodySize,
            cornerRadius: 0.002
        )
        let bodyMat = SimpleMaterial(
            color: .darkGray,
            roughness: 0.4,
            isMetallic: false
        )
        let body = ModelEntity(mesh: bodyMesh, materials: [bodyMat])

        let faceColor = UIColor(red: CGFloat(color.r) / 255,
                                green: CGFloat(color.g) / 255,
                                blue: CGFloat(color.b) / 255, alpha: 1)
        let lensMesh = MeshResource.generateBox(
            size: [lensDiameter, 0.002, lensDiameter]
        )
        let lens = ModelEntity(
            mesh: lensMesh,
            materials: [UnlitMaterial(color: faceColor)]
        )
        lens.position = [0, -lensDrop, 0]
        body.addChild(lens)

        body.position = [0, sensorDistance + lensDrop, 0]
        return body
    }
}
