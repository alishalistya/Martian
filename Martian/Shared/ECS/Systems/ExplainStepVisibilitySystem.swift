//
//  ExplainStepVisibilitySystem.swift
//  Martian
//

import RealityKit

struct ExplainStepVisibilitySystem: System {
    static let stepQuery = EntityQuery(where: .has(ExplainStepComponent.self))
    static let visibilityQuery = EntityQuery(where: .has(ExplainStepVisibilityComponent.self))

    init(scene: RealityKit.Scene) {}

    func update(context: SceneUpdateContext) {
        var currentStep: Int?
        for entity in context.scene.performQuery(Self.stepQuery) {
            currentStep = entity.components[ExplainStepComponent.self]?.currentStep
            break
        }
        guard let currentStep else { return }

        for entity in context.scene.performQuery(Self.visibilityQuery) {
            guard let visibility = entity.components[ExplainStepVisibilityComponent.self] else { continue }
            entity.isEnabled = visibility.isVisible(at: currentStep)
        }
    }
}
