//
//  PartConfig.swift
//  Martian
//
//  Tuning for the scattered parts, their hunt and their capture.
//

import CoreGraphics

enum PartConfig {
    // Parts scatter behind the robot anchor
    static let spawnYawOffset: Float = 140 * .pi / 180
    static let spawnDistance: Float = 1.4
    static let spawnHeightDrop: Float = 0.25

    // Spread parts and distance to other object
    static let spawnYawSpread: Float = 150 * .pi / 180
    static let spawnDistanceVariation: Float = 0.5
    static let spawnHeightVariation: Float = 0.25

    static let displaySize: Float = 0.12

    static let glowSize: Float = 1.5
    static let glowOpacity: Float = 0.7
    static let glowDepthOffset: Float = 0.08

    static let bobAmplitude: Float = 0.015
    static let bobSpeed: Float = 1.6
    static let highlightScale: Float = 1.06

    static let centeredScreenRadius: CGFloat = 120

    static let hintDelay: Duration = .seconds(4)

    // MARK: - Capture

    static let captureDistance: Float = 0.6

    static let captureFrameFraction: CGFloat = 0.45
    static let captureCenterToleranceFraction: CGFloat = 0.45

    static func captureFrameSize(in viewport: CGSize) -> CGFloat {
        min(viewport.width, viewport.height) * captureFrameFraction
    }

    static func captureCenterTolerance(in viewport: CGSize) -> CGFloat {
        captureFrameSize(in: viewport) * captureCenterToleranceFraction
    }

    static let captureFillRange: ClosedRange<CGFloat> = 0.55...1.8

    static let captureDwell: Float = 0.6

    static let captureDwellDecay: Float = 2
}
