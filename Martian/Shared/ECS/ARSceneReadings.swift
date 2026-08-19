//
//  ARSceneReadings.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  The one channel RealityKit systems use to publish state back to SwiftUI.
//

import CoreGraphics
import Foundation
import simd

// What the placement reticle is currently sitting on.
enum ReticleReading: Equatable {
    case unavailable
    case surface(transform: simd_float4x4, isPlacementAllowed: Bool)

    var isValid: Bool {
        if case .surface = self { return true }
        return false
    }

    var isPlacementAllowed: Bool {
        if case .surface(_, true) = self { return true }
        return false
    }

    // The world transform to place at, only when placement is allowed.
    var placementTransform: simd_float4x4? {
        if case let .surface(transform, true) = self { return transform }
        return nil
    }

    // Whatever the reticle is sitting on, placeable or not.
    var surfaceTransform: simd_float4x4? {
        if case let .surface(transform, _) = self { return transform }
        return nil
    }
}

/// Where the hunted part is relative to what the user is looking at.
/// `yawDelta` is signed: positive means the part is to the user's left.
struct PartGazeReading: Equatable {
    var isPartPresent: Bool = false
    var isOnScreen: Bool = false
    var isCentered: Bool = false
    var yawDelta: Float = 0

    static let unavailable = PartGazeReading()
}

/// What the user has to do to bring the part into its outline. Copy lives in the view.
enum CaptureGuidance: Equatable {
    case moveCloser
    case moveBack
}

/// How well the part being captured matches the on-screen silhouette.
/// `fillRatio` is how much of the frame the part covers — under 1 means step closer.
struct PartCaptureReading: Equatable {
    var isTracking: Bool = false
    var isOnScreen: Bool = false
    var isCloseEnough: Bool = false
    var isAligned: Bool = false
    var fillRatio: CGFloat = 0
    var centerOffset: CGFloat = .greatestFiniteMagnitude
    var progress: Float = 0
    var guidance: CaptureGuidance? = nil

    var isComplete: Bool { progress >= 1 }

    static let unavailable = PartCaptureReading()
}

/// Where on screen the tap-prompt marker belongs, while something is asking for a tap.
struct TapPromptReading: Equatable {
    var isVisible: Bool = false
    var screenPoint: CGPoint = .zero

    static let unavailable = TapPromptReading()
}

/// Where the board's assembly anchor projects on screen, while the hint is enabled.
struct BoardHintReading: Equatable {
    var isOnScreen: Bool = false
    var point: CGPoint = .zero

    static let unavailable = BoardHintReading()
}

@Observable
final class ARSceneReadings {
    var reticle: ReticleReading = .unavailable
    var partGaze: PartGazeReading = .unavailable
    var partCapture: PartCaptureReading = .unavailable
    var tapPrompt: TapPromptReading = .unavailable
    var boardHint: BoardHintReading = .unavailable

    // The colour under the reticle right now, while How It Works is aiming.
    var colorSample: RGBReading = RGBReading()
}
