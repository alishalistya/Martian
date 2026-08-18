//
//  TapPromptSystem.swift
//  Martian
//
//  Projects the spot beside a prompting entity onto the screen, so SwiftUI can
//  pulse a marker there. The scene keeps the position; the animation is the view's.
//

import ARKit
import RealityKit

struct TapPromptSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let session = context.scene.firstComponent(ARPlacementSessionComponent.self) else { return }

        let reading = Self.reading(in: context.scene, arView: session.arView)
        if session.readings.tapPrompt != reading {
            session.readings.tapPrompt = reading
        }
    }

    // Where the marker belongs on screen, or nothing while no entity is asking.
    private static func reading(in scene: Scene, arView: ARView?) -> TapPromptReading {
        guard let arView,
              let entity = scene.entities(with: TapPromptComponent.self).first(where: isPrompting),
              let prompt = entity.components[TapPromptComponent.self]
        else { return .unavailable }

        let bounds = entity.visualBounds(relativeTo: nil)
        let radius = bounds.extents.max() / 2
        let camera = arView.cameraTransform

        // Out along the viewer's own right, so the marker clears the robot
        // whichever side the user has walked round to.
        let toCamera = WorldGeometry.horizontalDirection(from: bounds.center, to: camera.translation)
        let side = toCamera.map(WorldGeometry.rightAxis(facing:)) ?? SIMD3<Float>(1, 0, 0)
        let point = bounds.center
            + SIMD3<Float>(0, radius * prompt.lift, 0)
            + side * (radius * prompt.side)

        guard camera.hasInFront(point), let projected = arView.project(point) else {
            return .unavailable
        }
        return TapPromptReading(isVisible: true, screenPoint: projected)
    }

    private static func isPrompting(_ entity: Entity) -> Bool {
        entity.components[TapPromptComponent.self]?.isEnabled == true
    }
}
