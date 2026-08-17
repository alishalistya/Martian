//
//  PartHuntSystem.swift
//  Martian
//
//  Reports where the nearest scattered part sits relative to the user's view.
//

import ARKit
import RealityKit

struct PartHuntSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let hunt = context.scene.firstComponent(PartHuntComponent.self) else { return }

        let parts = context.scene.entities(with: PartComponent.self)
        let gazes = Self.gazes(for: hunt, over: parts)

        let reading = gazes.min(by: Self.isCloser) ?? .unavailable
        if hunt.readings.partGaze != reading {
            hunt.readings.partGaze = reading
        }

        for (part, gaze) in zip(parts, gazes) {
            guard part.components[PartComponent.self]?.isHighlighted != gaze.isCentered else { continue }
            part.updateComponent(PartComponent.self) { $0.isHighlighted = gaze.isCentered }
        }
    }

    // One reading per part, in the order they were given; all blank while the hunt is off.
    private static func gazes(for hunt: PartHuntComponent, over parts: [Entity]) -> [PartGazeReading] {
        guard hunt.isEnabled, let arView = hunt.arView else {
            return Array(repeating: .unavailable, count: parts.count)
        }

        let camera = arView.cameraTransform
        return parts.map { gaze(at: $0, from: camera, in: arView) }
    }

    // Whether the part is on screen, centred, and which way to turn for it.
    private static func gaze(at part: Entity, from camera: Transform, in arView: ARView) -> PartGazeReading {
        let partPosition = part.position(relativeTo: nil)

        var reading = PartGazeReading()
        reading.isPartPresent = true
        reading.yawDelta = camera.yawDelta(to: partPosition)

        // Behind the camera still projects to a mirrored point, so reject it first.
        guard camera.hasInFront(partPosition), let projected = arView.project(partPosition) else {
            return reading
        }

        let bounds = arView.bounds
        guard bounds.contains(projected) else { return reading }

        let offset = hypot(projected.x - bounds.midX, projected.y - bounds.midY)
        reading.isOnScreen = true
        reading.isCentered = offset <= PartConfig.centeredScreenRadius
        return reading
    }

    // The part the user is closest to looking at wins: on screen first, then least turn.
    nonisolated private static func isCloser(_ lhs: PartGazeReading, _ rhs: PartGazeReading) -> Bool {
        guard lhs.isOnScreen == rhs.isOnScreen else { return lhs.isOnScreen }
        return abs(lhs.yawDelta) < abs(rhs.yawDelta)
    }
}
