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

    private weak var arView: ARView?
    private var anchor: AnchorEntity?
    private let entityFactory: EntityFactory

    // The placed board and the pose it returns to after presenting itself.
    private weak var board: Entity?
    private var boardRestingTransform = Transform()

    // The board's own mount point, found once when it lands, and the sensor
    // standing on it — built whole, revealed one part at a time.
    private weak var boardAssemblyAnchor: Entity?
    private weak var assembly: Entity?

    // The sensor core's lift, which waits out the arriving piece before it runs.
    private var sensorCoreFloat: Task<Void, Never>?
    private var isSensorCoreFloating = false

    // The finished sensor's inspection: where it stood before it was lifted,
    // the lift itself, and the gestures that turn it over once it is up.
    private var assemblyRestingTransform = Transform()
    private var sensorInspectionLift: Task<Void, Never>?
    private var isInspectingSensor = false
    private var sensorPinchRecognizer: UIPinchGestureRecognizer?
    private var sensorDragRecognizer: UIPanGestureRecognizer?
    private var sensorScaleAtStart: Float = 1

    // Told the first time the user pinches or drags the sensor they are shown.
    var onSensorZoom: (() -> Void)?
    var onSensorRotate: (() -> Void)?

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
        anchor.components.set(
            BoardHintComponent(arView: arView, readings: readings)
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

    // The "Assemble Here!" hint, tracked from the board's own assembly anchor.
    func setBoardHintEnabled(_ enabled: Bool) {
        anchor?.updateComponent(BoardHintComponent.self) { $0.isEnabled = enabled }
        if !enabled { readings.boardHint = .unavailable }
    }

    /// Runs the reticle for How It Works, where any surface is a valid colour to
    /// read. Placing the robot took the marker out of the scene, so bring one back.
    func setColorAimingEnabled(_ enabled: Bool) {
        anchor?.updateComponent(ARPlacementSessionComponent.self) { $0.isColorAimingEnabled = enabled }
        syncReticlePresence()
    }

    /// Pulses whatever is asking to be tapped — the robot, while its greeting
    /// asks the user to look through its eyes.
    func setTapPromptEnabled(_ enabled: Bool) {
        for entity in arView?.scene.entities(with: TapPromptComponent.self) ?? [] {
            entity.updateComponent(TapPromptComponent.self) { $0.isEnabled = enabled }
        }
    }

    /// Takes the robot out of its own point of view — looking through its eyes
    /// means not looking at it. Disabled, so it is neither drawn nor tappable.
    func setRobotHidden(_ hidden: Bool) {
        for robot in arView?.scene.entities(with: RobotComponent.self) ?? [] {
            robot.isEnabled = !hidden
        }
    }

    /// Shows the world the way the robot's sensor reads it right now; `nil` is
    /// the user's own view back.
    func setRobotVision(_ mode: RobotVisionMode?) {
        guard let arView else { return }

        if let mode {
            RobotVisionEffect.install(on: arView, mode: mode)
        } else {
            RobotVisionEffect.remove(from: arView)
        }
    }

    /// Keeps the marker in the scene while either gate wants it — one gate must
    /// never remove the reticle the other is still using.
    private func syncReticlePresence() {
        guard let session = anchor?.components[ARPlacementSessionComponent.self] else { return }

        if session.isPlacementEnabled || session.isColorAimingEnabled {
            addReticleIfMissing()
            // Placement keeps the authored size; colour aiming shrinks it.
            let scale = session.isColorAimingEnabled ? ReticleConfig.colorAimingScale : 1
            for reticle in arView?.scene.entities(with: ReticleComponent.self) ?? [] {
                reticle.scale = SIMD3<Float>(repeating: scale)
            }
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

        let resting = Transform(
            scale: .one,
            rotation: WorldGeometry.yawRotation(towards: axis),
            translation: robot.position(relativeTo: nil) + axis * BoardConfig.sideOffset
        )

        // Grows into place, so the arrival is something the eye can catch.
        board.transform = Transform(
            scale: .init(repeating: BoardConfig.revealScale),
            rotation: resting.rotation,
            translation: resting.translation
        )
        anchor.addChild(board)
        board.move(
            to: resting,
            relativeTo: anchor,
            duration: BoardConfig.revealDuration,
            timingFunction: .easeOut
        )

        self.board = board
        boardRestingTransform = resting
        // The board's asset names the spot; without it, its own origin will do.
        let assemblyAnchor = board.descendant(named: MartianScene.boardAssemblyAnchor) ?? board
        boardAssemblyAnchor = assemblyAnchor
        anchor.updateComponent(BoardHintComponent.self) { $0.target = assemblyAnchor }

        await addAssembly(to: assemblyAnchor, on: board)
        try? await Task.sleep(for: .seconds(BoardConfig.revealDuration))
    }

    /// Stands the sensor on the board's mount point, every part of it hidden
    /// until it is dropped in. It hangs off a wrapper rather than the anchor
    /// directly because the anchor inherits the board's normalising scale and
    /// the table asset's authored Z-up correction: cancelling both leaves the
    /// sensor upright and in metres, while still riding along with the board.
    /// Both are measured against the board's own root, which is upright and
    /// unscaled — measuring against the world would read whatever pose the
    /// board's arrival or its focus animation happens to be passing through.
    private func addAssembly(to assemblyAnchor: Entity, on board: Entity) async {
        let frame = Entity()
        frame.name = "SensorAssemblyFrame"
        assemblyAnchor.addChild(frame)

        frame.transform = Transform(
            scale: SIMD3<Float>(repeating: 1) / assemblyAnchor.scale(relativeTo: board),
            rotation: assemblyAnchor.orientation(relativeTo: board).inverse,
            translation: .zero
        )

        let assembly = await entityFactory.makeSensorAssembly()
        frame.addChild(assembly)
        self.assembly = assembly
        assemblyRestingTransform = assembly.transform
    }

    /// Pulls the user's focus to the board. The camera in an AR session is the
    /// device itself and cannot be flown, so the board comes to the viewer
    /// instead: it glides up to arm's length, turns one way and back the way a
    /// held object is shown, then settles onto the table again.
    func playBoardFocus() async {
        guard let board, let arView else { return }

        let sway = BoardConfig.presentSway

        await move(board, to: boardFocusTransform(camera: arView.cameraTransform, yaw: -sway),
                   over: BoardConfig.focusMoveDuration)
        await move(board, to: boardFocusTransform(camera: arView.cameraTransform, yaw: sway),
                   over: BoardConfig.presentDuration)
        await move(board, to: boardFocusTransform(camera: arView.cameraTransform, yaw: 0),
                   over: BoardConfig.presentDuration)
        await move(board, to: boardRestingTransform, over: BoardConfig.returnDuration)
    }

    // One leg of an animated move, awaited so legs can be written in sequence.
    private func move(_ entity: Entity, to transform: Transform, over duration: TimeInterval) async {
        entity.move(to: transform, relativeTo: nil, duration: duration, timingFunction: .easeInOut)
        try? await Task.sleep(for: .seconds(duration))
    }

    /// Where the board hangs while it has the screen: in front of the camera,
    /// tipped out of flat so its face reads, and turned by `yaw` about vertical.
    private func boardFocusTransform(camera: Transform, yaw: Float) -> Transform {
        let forward = camera.horizontalForward ?? SIMD3<Float>(0, 0, -1)
        let up = SIMD3<Float>(0, 1, 0)

        var translation = camera.translation + forward * BoardConfig.focusDistance
        translation.y = camera.translation.y - BoardConfig.focusHeightDrop
        translation = clearedOfRobot(translation)

        // Rotating the flat pose's own normal towards the camera keeps the tilt
        // direction correct whichever way the user is facing.
        let normal = simd_normalize(up + (-forward - up) * BoardConfig.focusTilt)
        let flat = WorldGeometry.yawRotation(towards: WorldGeometry.rightAxis(facing: forward))
            * simd_quatf(angle: BoardConfig.focusYawOffset, axis: up)

        return Transform(
            scale: .init(repeating: BoardConfig.focusScale),
            rotation: simd_quatf(angle: yaw, axis: up) * simd_quatf(from: up, to: normal) * flat,
            translation: translation
        )
    }

    /// Keeps the presented board out of the robot. Arm's length in front of the
    /// camera is often exactly where the robot is standing — it is what the user
    /// was looking at when the board arrived — so the board slides sideways, the
    /// short way, until the two are clear of each other. Height and the distance
    /// it hangs at are left as authored; only the sideways offset moves.
    private func clearedOfRobot(_ translation: SIMD3<Float>) -> SIMD3<Float> {
        guard let robot = arView?.scene.entities(with: RobotComponent.self).first else {
            return translation
        }

        // Both are taken as spheres: the board is tipped near upright and turns
        // as it presents, so a bound that ignores its orientation is the one
        // that holds for every leg.
        let bounds = robot.visualBounds(relativeTo: nil)
        let clearance = simd_length(bounds.extents) / 2
            + BoardConfig.width * BoardConfig.focusScale / 2
            + BoardConfig.focusClearance

        let offset = translation - bounds.center
        guard simd_length(offset) < clearance else { return translation }

        // Out along the ground, away from the robot; if the board is dead over
        // it, back towards the side it came from.
        let side = WorldGeometry.horizontalDirection(from: bounds.center, to: translation)
            ?? WorldGeometry.horizontalDirection(from: bounds.center, to: boardRestingTransform.translation)
            ?? SIMD3<Float>(1, 0, 0)

        // How far along that axis the pair sit a clearance apart.
        let along = simd_dot(offset, side)
        let across = simd_length_squared(offset) - along * along
        let reach = (clearance * clearance - across).squareRoot()

        return translation + side * (reach - along)
    }

    // MARK: - Attaching

    /// Takes the board out of the world, and the sensor standing on it with it.
    func removeBoard() {
        sensorCoreFloat?.cancel()
        sensorCoreFloat = nil
        isSensorCoreFloating = false

        arView?.scene.removeEntities(with: BoardComponent.self)
        board = nil
        boardAssemblyAnchor = nil
        assembly = nil
        setBoardHintEnabled(false)
        anchor?.updateComponent(BoardHintComponent.self) { $0.target = nil }
    }

    /// Brings the robot to arm's length in front of the camera, turned to face
    /// it, and fits the sensor there — the colour that was locked is rarely
    /// anywhere near where the robot is standing, and the AR camera cannot be
    /// flown to it. The robot and sensor are swapped in together as the one
    /// authored rig, and only once the glide has run, so the animation's first
    /// frame is not held through it. Returns how long it runs.
    func playRobotAssembly() async -> TimeInterval {
        guard let arView,
              let robot = arView.scene.entities(with: RobotComponent.self).first
        else { return RobotConfig.assembleAnimationDuration }

        await move(
            robot,
            to: robotAttachTransform(camera: arView.cameraTransform),
            over: RobotConfig.attachFocusDuration
        )
        return await entityFactory.playSensorAttach(on: robot)
    }

    /// Where the robot stands for that animation. The turn is written as a yaw
    /// rather than through `faceCamera`, so the glide animates it along with
    /// the move instead of snapping to it on arrival.
    private func robotAttachTransform(camera: Transform) -> Transform {
        let forward = camera.horizontalForward ?? SIMD3<Float>(0, 0, -1)

        var translation = camera.translation + forward * RobotConfig.attachFocusDistance
        translation.y = camera.translation.y - RobotConfig.attachFocusHeightDrop

        // Facing back down the camera's own heading, with the same offset its
        // landing used, so the robot is turned the way it was when it arrived.
        let heading = atan2(forward.x, forward.z) + RobotConfig.forwardYawOffset

        return Transform(
            scale: .one,
            rotation: simd_quatf(angle: heading, axis: [0, 1, 0]),
            translation: translation
        )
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

    /// Shows the part that was dropped on the board. Nothing is positioned
    /// here: the whole sensor was built with every part in its authored place,
    /// so assembling one is only a matter of switching it on and letting it
    /// drop the last of the way in.
    func assemblePart(_ kind: PartKind) {
        guard let part = assembledPart(kind) else { return }
        revealPiece(part)
    }

    /// Swaps the four filter chips for the one Bayer filter they make together,
    /// which is what the finished sensor carries, on top of the photodiode.
    func showBayerFilter() {
        guard let assembly,
              let filter = assembly.descendant(with: BayerFilterComponent.self, matching: { _ in true })
        else { return }

        for kind in PartKind.filterChips {
            assembledPart(kind)?.isEnabled = false
        }
        filter.isEnabled = true
    }

    /// Lifts the photodiode and its filter into the air, once both are on the
    /// board, so the robot can talk about them. Waits out the arriving piece's
    /// own drop first, or the two animations would fight over it.
    func floatSensorCore() {
        guard let assembly else { return }

        sensorCoreFloat?.cancel()
        sensorCoreFloat = Task { @MainActor in
            try? await Task.sleep(for: .seconds(BoardConfig.assemblyRevealDuration))
            guard !Task.isCancelled else { return }

            isSensorCoreFloating = true
            entityFactory.floatSensorCore(in: assembly)
        }
    }

    /// Puts the pair back down where the rest of the sensor is being built.
    /// A card dismissed before the lift has even run cancels it instead: there
    /// is nothing up yet, and settling anyway would push the pair through the
    /// board.
    func settleSensorCore() {
        sensorCoreFloat?.cancel()
        sensorCoreFloat = nil

        guard let assembly, isSensorCoreFloating else { return }
        isSensorCoreFloating = false
        entityFactory.settleSensorCore(in: assembly)
    }

    /// Takes the assembled sensor off the board. How It Works stands its own
    /// sensor on the locked surface, and two of them in the room read as a bug.
    func setAssemblyHidden(_ hidden: Bool) {
        assembly?.isEnabled = !hidden
    }

    // MARK: - Inspection

    /// Floats the finished sensor off the board so it can be turned over, and
    /// takes it back down again. The gestures are installed only once the lift
    /// has run: they drive `ZoomableComponent` and `RotatableComponent`, whose
    /// systems write the transform every frame, which would cancel the lift's
    /// own animation mid-flight.
    func setSensorInspectionEnabled(_ enabled: Bool) {
        guard enabled != isInspectingSensor else { return }
        isInspectingSensor = enabled

        // While it is up, the hint follows the sensor itself rather than the
        // spot on the board it lifted off.
        anchor?.updateComponent(BoardHintComponent.self) {
            $0.target = enabled ? assembly : boardAssemblyAnchor
        }

        if enabled {
            liftSensorForInspection()
        } else {
            endSensorInspection()
        }
    }

    private func liftSensorForInspection() {
        guard let assembly, let arView else { return }

        var lifted = assemblyRestingTransform
        lifted.translation.y += BoardConfig.inspectFloatHeight
        assembly.move(
            to: lifted,
            relativeTo: assembly.parent,
            duration: BoardConfig.inspectFloatDuration,
            timingFunction: .easeInOut
        )

        sensorInspectionLift?.cancel()
        sensorInspectionLift = Task { @MainActor [weak self, weak assembly, weak arView] in
            try? await Task.sleep(for: .seconds(BoardConfig.inspectFloatDuration))
            guard !Task.isCancelled, let self, isInspectingSensor,
                  let assembly, let arView
            else { return }

            assembly.components.set(ZoomableComponent(gain: BoardConfig.inspectZoomGain))
            assembly.components.set(RotatableComponent(rotation: assembly.transform.rotation))
            installInspectionGestures(on: arView)
        }
    }

    // Back down where it was built, upright and at the size it was drawn.
    private func endSensorInspection() {
        sensorInspectionLift?.cancel()
        sensorInspectionLift = nil
        removeInspectionGestures()

        guard let assembly else { return }
        assembly.components.remove(ZoomableComponent.self)
        assembly.components.remove(RotatableComponent.self)
        assembly.move(
            to: assemblyRestingTransform,
            relativeTo: assembly.parent,
            duration: BoardConfig.inspectFloatDuration,
            timingFunction: .easeInOut
        )
    }

    private func installInspectionGestures(on arView: ARView) {
        guard sensorPinchRecognizer == nil, sensorDragRecognizer == nil else { return }

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handleSensorPinch(_:)))
        arView.addGestureRecognizer(pinch)
        sensorPinchRecognizer = pinch

        let drag = UIPanGestureRecognizer(target: self, action: #selector(handleSensorDrag(_:)))
        drag.minimumNumberOfTouches = 1
        drag.maximumNumberOfTouches = 1
        arView.addGestureRecognizer(drag)
        sensorDragRecognizer = drag
    }

    private func removeInspectionGestures() {
        if let arView {
            if let pinch = sensorPinchRecognizer { arView.removeGestureRecognizer(pinch) }
            if let drag = sensorDragRecognizer { arView.removeGestureRecognizer(drag) }
        }
        sensorPinchRecognizer = nil
        sensorDragRecognizer = nil
    }

    @objc private func handleSensorPinch(_ recognizer: UIPinchGestureRecognizer) {
        guard let assembly else { return }

        switch recognizer.state {
        case .began:
            sensorScaleAtStart = assembly.components[ZoomableComponent.self]?.scale ?? 1
        case .changed:
            onSensorZoom?()
            let gain = assembly.components[ZoomableComponent.self]?.gain ?? BoardConfig.inspectZoomGain
            let scale = sensorScaleAtStart * pow(Float(recognizer.scale), gain)
            let range = BoardConfig.inspectZoomRange
            assembly.components[ZoomableComponent.self]?.scale =
                min(max(scale, range.lowerBound), range.upperBound)
        default:
            break
        }
    }

    @objc private func handleSensorDrag(_ recognizer: UIPanGestureRecognizer) {
        guard let assembly, recognizer.state == .changed else { return }
        onSensorRotate?()

        let translation = recognizer.translation(in: recognizer.view)
        let sensitivity = BoardConfig.inspectRotationSensitivity
        let yaw = simd_quatf(angle: Float(translation.x) * sensitivity, axis: [0, 1, 0])
        let pitch = simd_quatf(angle: Float(translation.y) * sensitivity, axis: [1, 0, 0])

        let current = assembly.components[RotatableComponent.self]?.rotation ?? assembly.transform.rotation
        assembly.components[RotatableComponent.self]?.rotation = yaw * pitch * current
        recognizer.setTranslation(.zero, in: recognizer.view)
    }

    private func assembledPart(_ kind: PartKind) -> Entity? {
        assembly?.descendant(with: AssembledPartComponent.self, matching: { $0.kind == kind })
    }

    // Drops a piece of the sensor in from a little above, small to full size.
    private func revealPiece(_ piece: Entity) {
        // The pieces sit inside the sensor's own normalising scale, so the drop
        // is divided back out of it to stay the height in metres it is written as.
        let contentScale = max(piece.parent?.scale.y ?? 1, .ulpOfOne)
        let resting = piece.transform
        var arriving = resting
        arriving.scale *= BoardConfig.assemblyRevealScale
        arriving.translation.y += BoardConfig.assemblyDropHeight / contentScale

        piece.transform = arriving
        piece.isEnabled = true
        piece.move(
            to: resting,
            relativeTo: piece.parent,
            duration: BoardConfig.assemblyRevealDuration,
            timingFunction: .easeOut
        )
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

        setSensorInspectionEnabled(false)
        arView.scene.removeEntities(with: RobotComponent.self, includingAnchor: true)
        arView.scene.removeEntities(with: BoardComponent.self)
        arView.scene.removeEntities(with: PartComponent.self)
        board = nil
        boardAssemblyAnchor = nil
        assembly = nil
        sensorCoreFloat?.cancel()
        sensorCoreFloat = nil
        isSensorCoreFloating = false
        setBoardHintEnabled(false)
        anchor?.updateComponent(BoardHintComponent.self) { $0.target = nil }
        setCaptureTarget(nil)
        setRobotVision(nil)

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

    // True when the point landed on the board — where a dragged part assembles.
    func isBoard(at point: CGPoint) -> Bool {
        guard let tapped = arView?.entity(at: point) else { return false }
        return tapped.ancestor(with: BoardComponent.self) != nil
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
