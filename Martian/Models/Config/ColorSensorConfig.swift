//
//  ColorSensorConfig.swift
//  Martian
//
//  Tunables for the How It Works colour-sensor explainer.
//

import CoreGraphics

enum ColorSensorConfig {

    // How far the virtual sensor floats above the sampled surface, in metres.
    static let sensorDistance: Float = 0.04

    // The reticle plane the colour is sampled through, in metres.
    static let aimingReticleSize: Float = 0.012

    // Scale the sensor jumps to when the explanation begins.
    static let explainZoom: Float = 5

    // Pinch sensitivity — the exponent applied to the gesture's raw scale.
    static let zoomGain: Float = 2.2

    // Drag-to-rotate sensitivity, in radians per point of translation.
    static let rotationSensitivity: Float = .pi / 180 * 0.4

    // Fraction of the camera frame kept for the locked surface snapshot.
    static let snapshotCropFraction: CGFloat = 0.15
}
