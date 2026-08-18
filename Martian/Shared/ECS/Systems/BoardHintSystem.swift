//
//  BoardHintSystem.swift
//  Martian
//
//  Reports where the board's assembly anchor sits on screen, while enabled.
//

import ARKit
import RealityKit

struct BoardHintSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let hint = context.scene.firstComponent(BoardHintComponent.self) else { return }

        let reading = Self.reading(for: hint)
        if hint.readings.boardHint != reading {
            hint.readings.boardHint = reading
        }
    }

    private static func reading(for hint: BoardHintComponent) -> BoardHintReading {
        guard hint.isEnabled, let arView = hint.arView, let target = hint.target else { return .unavailable }

        let camera = arView.cameraTransform
        let position = target.position(relativeTo: nil)

        guard camera.hasInFront(position), let projected = arView.project(position) else {
            return .unavailable
        }
        guard arView.bounds.contains(projected) else { return .unavailable }

        return BoardHintReading(isOnScreen: true, point: projected)
    }
}
