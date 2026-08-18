//
//  PartConfig.swift
//  Martian
//
//  Tuning for the scattered parts, their hunt and their capture.
//

import CoreGraphics

enum PartConfig {
    // Parts scatter behind the user's shoulder, so finding them takes a real turn.
    static let spawnYawOffset: Float = 140 * .pi / 180
    static let spawnDistance: Float = 1.4
    static let spawnHeightDrop: Float = 0.25

    // How wide the parts are fanned out, and how much they vary from each other.
    static let spawnYawSpread: Float = 150 * .pi / 180
    static let spawnDistanceVariation: Float = 0.5
    static let spawnHeightVariation: Float = 0.25

    // Real components are millimetres, so every part is shown at one hunt size.
    static let displaySize: Float = 0.12

    // The haze each part floats in, so a millimetre-scale component still reads
    // against a busy room. A multiple of `displaySize`, and its peak alpha.
    static let glowSize: Float = 1.5
    static let glowOpacity: Float = 0.7

    // How far behind the part the haze is parked, so the geometry never sits
    // inside it. Roughly half the part's depth is enough to clear it.
    static let glowDepthOffset: Float = 0.08

    static let bobAmplitude: Float = 0.015
    static let bobSpeed: Float = 1.6
    static let highlightScale: Float = 1.06

    // How close to the screen centre a part must be to read as "tappable".
    static let centeredScreenRadius: CGFloat = 120

    // Grace period before the turn hint appears.
    static let hintDelay: Duration = .seconds(4)

    // MARK: - Capture

    // How near the user has to stand before a part can be captured.
    static let captureDistance: Float = 0.6

    // The on-screen silhouette the part is matched against, as a share of the
    // viewport's short edge so one frame fits every device and orientation.
    static let captureFrameFraction: CGFloat = 0.45
    static let captureCenterToleranceFraction: CGFloat = 0.45

    static func captureFrameSize(in viewport: CGSize) -> CGFloat {
        min(viewport.width, viewport.height) * captureFrameFraction
    }

    static func captureCenterTolerance(in viewport: CGSize) -> CGFloat {
        captureFrameSize(in: viewport) * captureCenterToleranceFraction
    }

    // Deliberately loose: the part only has to roughly fill and sit inside the frame.
    static let captureFillRange: ClosedRange<CGFloat> = 0.55...1.8

    // How long the part must stay matched before it is collected.
    static let captureDwell: Float = 0.6

    // Dwell drains this much faster than it fills, so a wobble is forgiving.
    static let captureDwellDecay: Float = 2
}
