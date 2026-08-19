//
//  ColorSensorConfig.swift
//  Martian
//
//  Tunables for the How It Works colour-sensor explainer.
//

import CoreGraphics

enum ColorSensorConfig {
    static let sensorDistance: Float = 0.04
    static let aimingReticleSize: Float = 0.012
    static let explainZoom: Float = 5
    static let zoomGain: Float = 2.2
    static let rotationSensitivity: Float = .pi / 180 * 0.4
    static let snapshotCropFraction: CGFloat = 0.15
}
