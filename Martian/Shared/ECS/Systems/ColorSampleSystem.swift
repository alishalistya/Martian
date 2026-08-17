//
//  ColorSampleSystem.swift
//  Martian
//
//  Reads the colour at the centre of the camera frame while How It Works aims.
//

import ARKit
import RealityKit

struct ColorSampleSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let session = context.scene.firstComponent(ARPlacementSessionComponent.self),
              session.isColorAimingEnabled,
              let frame = session.arView?.session.currentFrame
        else { return }

        let reading = ColorSampling.sampleCenterRGB(frame.capturedImage)
        if session.readings.colorSample != reading {
            session.readings.colorSample = reading
        }
    }
}
