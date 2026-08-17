//
//  SensorEntity.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
import Foundation
import MartianContent

enum SensorEntityFactory {
    static let targetHeight: Float = 0.02
    static var lensDrop: Float { targetHeight / 2 }

    static func make(sensorDistance: Float) async throws -> Entity {
        let body = try await Entity(
            named: "Color Sensor [Completed]",
            in: martianContentBundle
        )

        let rawExtents = body.visualBounds(relativeTo: nil).extents
        let scaleFactor = targetHeight / rawExtents.y
        body.scale = SIMD3(repeating: scaleFactor)
        body.transform.rotation = simd_quatf(
            angle: .pi/2,
            axis: SIMD3<Float>(1, 0, 0)
        )

        let centerOffset = body.visualBounds(relativeTo: nil).center

        body.position = [-centerOffset.x,
                          sensorDistance + lensDrop - centerOffset.y,
                          -centerOffset.z]
        return body
    }
}
