//
//  SensorComponent.swift
//  Martian
//
//  Created by Shem Josh Lowell on 31/07/26.
//

import SwiftUI
import simd

struct SensorComponent: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let description: String
    let entityName: String
    let cameraPosition: SIMD3<Float>
    
    static let sampleData: [SensorComponent] = [
        SensorComponent(
                    title: "Optical Lens",
                    description: "Focuses incoming light onto the sensor die with minimal chromatic aberration.",
                    entityName: "Lens",
                    cameraPosition: SIMD3<Float>(0, 0.3, 1.1)
                ),
                SensorComponent(
                    title: "Photodiode Array",
                    description: "RGB + clear photodiodes measure light intensity across the visible spectrum.",
                    entityName: "PhotodiodeArray",
                    cameraPosition: SIMD3<Float>(0.6, 0.2, 0.9)
                ),
                SensorComponent(
                    title: "PCB & Controller",
                    description: "The onboard IC converts analog readings into a calibrated digital color value.",
                    entityName: "PCB",
                    cameraPosition: SIMD3<Float>(-0.7, 0.25, 0.9)
                ),
                SensorComponent(
                    title: "Diffuser Cap",
                    description: "Scatters incoming light evenly across the array to reduce measurement noise.",
                    entityName: "Diffuser",
                    cameraPosition: SIMD3<Float>(0, 0.7, 1.0)
                ),
                SensorComponent(
                    title: "Housing & Connector",
                    description: "The molded shell and 4-pin interface that ties the sensor into the host device.",
                    entityName: "Housing",
                    cameraPosition: SIMD3<Float>(0, -0.4, 1.2)
                )
        ]
}
