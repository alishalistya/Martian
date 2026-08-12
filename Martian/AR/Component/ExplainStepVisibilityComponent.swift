//
//  ExplainStepVisibilityComponent.swift
//  Martian
//

import RealityKit

/// Drives an entity's visibility from the current explain step.
///
/// By default an entity appears at `minStep` and stays visible for every step after it.
/// Set `maxStep` to bound the other end — e.g. `minStep: 1, maxStep: 1` for something that
/// belongs to Step 1 alone and should disappear again once the user moves on.
struct ExplainStepVisibilityComponent: RealityKit.Component {
    let minStep: Int
    let maxStep: Int?

    init(minStep: Int, maxStep: Int? = nil) {
        self.minStep = minStep
        self.maxStep = maxStep
    }

    /// Whether the entity should be visible on `step`.
    func isVisible(at step: Int) -> Bool {
        guard step >= minStep else { return false }
        guard let maxStep else { return true }
        return step <= maxStep
    }
}
