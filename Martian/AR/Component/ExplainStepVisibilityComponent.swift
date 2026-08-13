//
//  ExplainStepVisibilityComponent.swift
//  Martian
//

import RealityKit

struct ExplainStepVisibilityComponent: RealityKit.Component {
    let minStep: Int
    let maxStep: Int?

    init(minStep: Int, maxStep: Int? = nil) {
        self.minStep = minStep
        self.maxStep = maxStep
    }

    func isVisible(at step: Int) -> Bool {
        guard step >= minStep else { return false }
        guard let maxStep else { return true }
        return step <= maxStep
    }
}
