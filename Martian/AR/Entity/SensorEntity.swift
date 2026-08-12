//
//  SensorEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

enum SensorEntityFactory {
    static let targetHeight: Float = 0.02
    static let lensDiameter: Float = 0.010
    static var lensDrop: Float { targetHeight / 2 }
    
    static func make(color: RGBReading, sensorDistance: Float) async throws -> Entity {
        let body = try await Entity(
            named: "Color Sensor [Completed]",
            in: Bundle.main
        )
        
        let rawExtents = body.visualBounds(relativeTo: nil).extents
        let scaleFactor = targetHeight / rawExtents.y
        body.scale = SIMD3(repeating: scaleFactor)
        body.transform.rotation = simd_quatf(
            angle: .pi/2,
            axis: SIMD3<Float>(1, 0, 0)
        )
        
        let centerOffset = body.visualBounds(relativeTo: nil).center
        
        // to be removed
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
        
        body.position = [-centerOffset.x,
                          sensorDistance + lensDrop - centerOffset.y,
                          -centerOffset.z]
        return body
    }
}
