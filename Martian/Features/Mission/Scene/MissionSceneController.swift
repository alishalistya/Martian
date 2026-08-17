//
//  MissionSceneController.swift
//  Martian
//
//  Owns the AR scene: the world anchor the systems read, and the entities in it.
//

import ARKit
import RealityKit

@MainActor
final class MissionSceneController {

    // What the systems publish back to SwiftUI.
    let readings = ARSceneReadings()

    // The outline of each part, traced from the entity as it is scattered.
    let outlines = PartOutlineLibrary()

    private weak var arView: ARView?
    private var anchor: AnchorEntity?
    private let entityFactory: EntityFactory

    init(entityFactory: EntityFactory) {
        self.entityFactory = entityFactory
    }

    // MARK: - Setup

    // Rebuilds the world anchor carrying the session components and the reticle.
    func attach(to arView: ARView, isPlacementEnabled: Bool, isCoachingActive: Bool, isHuntingParts: Bool) {
        self.arView = arView
        anchor?.removeFromParent()

        let anchor = AnchorEntity(world: matrix_identity_float4x4)
        anchor.name = "PlacementSession"
        anchor.components.set(
            ARPlacementSessionComponent(
                arView: arView,
                readings: readings,
                isCoachingActive: isCoachingActive,
                isPlacementEnabled: isPlacementEnabled
            )
        )
        anchor.components.set(
            PartHuntComponent(arView: arView, readings: readings, isEnabled: isHuntingParts)
        )
        anchor.components.set(
            PartCaptureComponent(arView: arView, readings: readings)
        )

        arView.scene.addAnchor(anchor)
        self.anchor = anchor

        addReticleIfMissing()
    }

    // MARK: - Gates

    func setPlacementEnabled(_ enabled: Bool) {
        anchor?.updateComponent(ARPlacementSessionComponent.self) { $0.isPlacementEnabled = enabled }
        syncReticlePresence()
    }

    func setCoachingActive(_ active: Bool) {
        anchor?.updateComponent(ARPlacementSessionComponent.self) { $0.isCoachingActive = active }
        if active { readings.reticle = .unavailable }
    }

    func setPartHuntEnabled(_ enabled: Bool) {
        anchor?.updateComponent(PartHuntComponent.self) { $0.isEnabled = enabled }
        if !enabled { readings.partGaze = .unavailable }
    }

    /// Runs the reticle for How It Works, where any surface is a valid colour to
    /// read. Placing the robot took the marker out of the scene, so bring one back.
    func setColorAimingEnabled(_ enabled: Bool) {
        anchor?.updateComponent(ARPlacementSessionComponent.self) { $0.isColorAimingEnabled = enabled }
        syncReticlePresence()
    }

    /// Shows the world the way the robot sees it: no colour at all.
    func setMonoVisionEnabled(_ enabled: Bool) {
        guard let arView else { return }

        if enabled {
            MonoVisionEffect.install(on: arView)
        } else {
            MonoVisionEffect.remove(from: arView)
        }
    }

    /// Keeps the marker in the scene while either gate wants it — one gate must
    /// never remove the reticle the other is still using.
    private func syncReticlePresence() {
        guard let session = anchor?.components[ARPlacementSessionComponent.self] else { return }

        if session.isPlacementEnabled || session.isColorAimingEnabled {
            addReticleIfMissing()
        } else {
            arView?.scene.removeEntities(with: ReticleComponent.self)
            readings.reticle = .unavailable
        }
    }

    private func addReticleIfMissing() {
        guard let arView, let anchor,
              arView.scene.entities(with: ReticleComponent.self).isEmpty
        else { return }

        let reticle = entityFactory.makeReticle()
        reticle.isEnabled = false // hidden until the first valid hit
        anchor.addChild(reticle)
    }

    // MARK: - Placement

    // Places the robot where the reticle sits; false if there is nowhere to put it.
    func placeRobot() async -> Bool {
        guard let transform = readings.reticle.placementTransform, let arView else { return false }

        let anchor = AnchorEntity(world: transform)
        let robot = await entityFactory.makeRobot()
        robot.position = .zero
        anchor.addChild(robot)
        arView.scene.addAnchor(anchor)

        faceCamera(robot, yawOffset: RobotConfig.forwardYawOffset)
        captureViewerRightAxis(on: robot)
        entityFactory.startIdleAnimation(on: robot)

        arView.scene.removeEntities(with: ReticleComponent.self)
        return true
    }

    // Sets the board down beside the robot, at its height and squared up to it.
    func placeBoard() async {
        guard let arView, let anchor else { return }

        arView.scene.removeEntities(with: BoardComponent.self)

        guard let robot = arView.scene.entities(with: RobotComponent.self).first,
              let component = robot.components[RobotComponent.self]
        else { return }

        let axis = component.viewerRightAxis
        let board = await entityFactory.makeBoard()

        board.transform = Transform(
            scale: .one,
            rotation: WorldGeometry.yawRotation(towards: axis),
            translation: robot.position(relativeTo: nil) + axis * BoardConfig.sideOffset
        )
        anchor.addChild(board)
    }

    // MARK: - Parts

    // Scatters every part around the user, fanned out behind their shoulder.
    func scatterParts(_ kinds: [PartKind]) async {
        guard let arView, let anchor else { return }

        arView.scene.removeEntities(with: PartComponent.self)

        for (index, kind) in kinds.enumerated() {
            let part = await entityFactory.makePart(kind)
            part.transform = partSpawnTransform(index: index, of: kinds.count)
            part.updateComponent(PartComponent.self) { $0.baseHeight = part.position.y }
            anchor.addChild(part)

            Task { await outlines.capture(kind, from: part) }
        }
    }

    // Points the capture system at the part the user tapped; nil ends the capture.
    func setCaptureTarget(_ part: Entity?) {
        anchor?.updateComponent(PartCaptureComponent.self) {
            $0.target = part
            $0.progress = 0
        }
        readings.partCapture = .unavailable
    }

    // Takes the part out of the world once it has been captured.
    func removePart(_ part: Entity) {
        part.removeFromParent()
    }

    /// Where a scattered part lands: fanned around the shoulder of whoever is
    /// holding the phone right now, each one at its own distance and height.
    private func partSpawnTransform(index: Int, of count: Int) -> Transform {
        guard let camera = arView?.cameraTransform else { return Transform() }

        let forward = camera.horizontalForward ?? SIMD3<Float>(0, 0, -1)
        let spread = count > 1 ? Float(index) / Float(count - 1) - 0.5 : 0
        let yaw = PartConfig.spawnYawOffset + spread * PartConfig.spawnYawSpread
        let turn = simd_quatf(angle: yaw, axis: [0, 1, 0])

        // Alternating so neighbours in the fan never line up at the same reach.
        let stagger = index.isMultiple(of: 2) ? Float(1) : Float(-1)
        let distance = PartConfig.spawnDistance + stagger * PartConfig.spawnDistanceVariation / 2

        var position = camera.translation + turn.act(forward) * distance
        position.y = camera.translation.y - PartConfig.spawnHeightDrop
            + stagger * PartConfig.spawnHeightVariation / 2

        return Transform(translation: position)
    }

    // Removes the placed robot, the board and any scattered parts.
    func clear() {
        guard let arView else { return }

        arView.scene.removeEntities(with: RobotComponent.self, includingAnchor: true)
        arView.scene.removeEntities(with: BoardComponent.self)
        arView.scene.removeEntities(with: PartComponent.self)
        setCaptureTarget(nil)
        setMonoVisionEnabled(false)
        outlines.removeAll()

        readings.reticle = .unavailable
        readings.partGaze = .unavailable
    }

    // MARK: - Hit testing

    // The part entity under the tap, if the user hit one.
    func part(at point: CGPoint) -> Entity? {
        guard let tapped = arView?.entity(at: point) else { return nil }
        return tapped.ancestor(with: PartComponent.self)
    }

    // True when the tap landed on the placed robot.
    func isRobot(at point: CGPoint) -> Bool {
        guard let tapped = arView?.entity(at: point) else { return false }
        return tapped.ancestor(with: RobotComponent.self) != nil
    }

    // MARK: - Orientation

    // Turns the entity to face the camera, flat on the ground.
    private func faceCamera(_ entity: Entity, yawOffset: Float) {
        guard let arView else { return }

        let entityPosition = entity.position(relativeTo: nil)
        var cameraPosition = arView.cameraTransform.translation
        cameraPosition.y = entityPosition.y

        guard simd_length(cameraPosition - entityPosition) > .ulpOfOne else { return }
        entity.look(at: cameraPosition, from: entityPosition, relativeTo: nil)

        guard yawOffset != 0 else { return }
        entity.orientation *= simd_quatf(angle: yawOffset, axis: [0, 1, 0])
    }

    // Records which way the user's right pointed when the robot landed.
    private func captureViewerRightAxis(on robot: Entity) {
        guard let arView,
              let toCamera = WorldGeometry.horizontalDirection(
                  from: robot.position(relativeTo: nil),
                  to: arView.cameraTransform.translation
              )
        else { return }

        robot.updateComponent(RobotComponent.self) {
            $0.viewerRightAxis = WorldGeometry.rightAxis(facing: toCamera)
        }
    }
}
