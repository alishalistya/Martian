//
//  PlacementState.swift
//  Martian
//
//  Created by Shem Josh Lowell on 11/08/26.
//  The one channel RealityKit systems use to publish state back to SwiftUI.
//

import Foundation
import simd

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

    /// The world transform to place at, only when placement is actually allowed.
    var placementTransform: simd_float4x4? {
        if case let .surface(transform, true) = self { return transform }
        return nil
    }
}

@Observable
final class PlacementState {
    var reticle: ReticleReading = .unavailable
}
