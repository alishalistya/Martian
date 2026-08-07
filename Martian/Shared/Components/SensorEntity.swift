//
//  SensorEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

enum SensorEntityFactory {
    static func make(color: RGBReading, sensorDistance: Float) -> ModelEntity {
        let bodyMesh = MeshResource.generateBox(size: [0.04, 0.02, 0.04], cornerRadius: 0.004)
        let bodyMat = SimpleMaterial(color: .darkGray, roughness: 0.4, isMetallic: false)
        let body = ModelEntity(mesh: bodyMesh, materials: [bodyMat])

        let faceColor = UIColor(red: CGFloat(color.r) / 255,
                                 green: CGFloat(color.g) / 255,
                                 blue: CGFloat(color.b) / 255, alpha: 1)
        let lensMesh = MeshResource.generateBox(size: [0.02, 0.004, 0.02])
        let lens = ModelEntity(mesh: lensMesh, materials: [UnlitMaterial(color: faceColor)])
        lens.position = [0, -0.012, 0]
        body.addChild(lens)

        body.position = [0, sensorDistance, 0]
        return body
    }
}
