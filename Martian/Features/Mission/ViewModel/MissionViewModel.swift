//
//  MissionViewModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//  Drives the mission flow and feeds the phase overlays. The AR session and
//  the scene belong to the two controllers it owns.
//

import ARKit
import Foundation
import RealityKit

@MainActor
@Observable
final class MissionViewModel {

    private(set) var missionPhase: MissionPhase
    private(set) var assemblyStage: AssemblyStage = .intro
    private(set) var howItWorksStage: HowItWorksStage = .aiming
    private(set) var isRobotPlaced: Bool = false
    private(set) var collectedParts: [PartKind] = []

    // The part being captured right now, and the entity it lives on.
    private(set) var activePart: PartKind?
    private var activePartEntity: Entity?

    // How It Works: the colour that was locked, and which step is on screen.
    private(set) var lockedRGB = RGBReading()
    private(set) var explainStep = 1
    private(set) var hasZoomed = false
    private(set) var hasRotated = false
    private(set) var showsGestureTips = false

    private let session = ARSessionController()
    private let scene: MissionSceneController
    private let colorSensor = ColorSensorSceneController()

    init(
        entityFactory: EntityFactory? = nil,
        startingPhase: MissionPhase = .story
    ) {
        self.scene = MissionSceneController(entityFactory: entityFactory ?? MartianEntityFactory())
        #if DEBUG
        self.missionPhase = MissionPhase.debugOverride ?? startingPhase
        #else
        self.missionPhase = startingPhase
        #endif

        session.onInterruptionEnded = { [weak self] in self?.resetCalibration() }
        colorSensor.onZoomGesture = { [weak self] in self?.hasZoomed = true }
        colorSensor.onRotateGesture = { [weak self] in self?.hasRotated = true }
    }

    // MARK: - Overlay state

    var isCoachingActive: Bool { session.isCoachingActive }
    var isReticleValid: Bool { scene.readings.reticle.isValid }
    var isPlacementAllowed: Bool { scene.readings.reticle.isPlacementAllowed }

    // Derived from the scene, so it cannot drift from it.
    var calibrationPhase: CalibrationPhase {
        if isRobotPlaced { return .placed }
        guard session.isRunning else { return .initializing }
        if isReticleValid || session.detectedPlaneCount > 0 { return .aiming }
        return .searchingForSurface
    }

    var collectedComponentCount: Int { collectedParts.count }

    // nil once the part is on screen — there is nothing left to point at.
    var partTurnHint: TurnHint? {
        let gaze = scene.readings.partGaze
        guard gaze.isPartPresent, !gaze.isOnScreen else { return nil }
        return gaze.yawDelta > 0 ? .left : .right
    }

    // The traced part outlines the overlays draw.
    var partOutlines: PartOutlineLibrary { scene.outlines }

    var partCapture: PartCaptureReading { scene.readings.partCapture }
    var isCaptureComplete: Bool { partCapture.isComplete }

    // MARK: - How It Works

    // The colour under the reticle while aiming, frozen once it is locked.
    var liveRGB: RGBReading { scene.readings.colorSample }
    var displayedRGB: RGBReading { howItWorksStage.isAiming ? liveRGB : lockedRGB }

    var currentExplainStep: ExplainStepContent { ExplainStepLibrary.steps[explainStep - 1] }
    var explainStepCount: Int { ExplainStepLibrary.steps.count }
    var isFirstExplainStep: Bool { explainStep == 1 }
    var isLastExplainStep: Bool { explainStep == explainStepCount }

    var showsZoomTip: Bool { showsGestureTips && !hasZoomed }
    var showsRotateTip: Bool { showsGestureTips && !hasRotated }

    // MARK: - Session lifecycle

    // Starts the session and builds the scene for the current phase.
    func startAR(in arView: ARView) {
        session.start(on: arView)
        scene.attach(
            to: arView,
            isPlacementEnabled: missionPhase.allowsPlacement,
            isCoachingActive: session.isCoachingActive,
            isHuntingParts: assemblyStage.isHuntingParts
        )
        // Covers `-startPhase howItWorks`, which lands here already aiming.
        scene.setColorAimingEnabled(missionPhase == .howItWorks && howItWorksStage.isAiming)
    }

    // Clears the placed entities and restarts at calibration.
    func resetCalibration() {
        guard let arView = session.arView else { return }

        scene.clear()
        colorSensor.clear()
        isRobotPlaced = false
        assemblyStage = .intro
        howItWorksStage = .aiming
        lockedRGB = RGBReading()
        explainStep = 1
        showsGestureTips = false
        collectedParts = []
        activePart = nil
        activePartEntity = nil
        missionPhase = .calibration
        session.prepareForRestart()
        // Nothing is coaching until the overlay says so; leaving it set would
        // suspend the reticle's raycast for the whole restarted session.
        setCoachingActive(false)

        startAR(in: arView)
    }

    func setCoachingActive(_ active: Bool) {
        session.setCoachingActive(active)
        scene.setCoachingActive(active)
    }

    // MARK: - Mission flow

    func advanceMissionPhase() {
        guard let next = missionPhase.next else { return }
        missionPhase = next
        scene.setPlacementEnabled(missionPhase.allowsPlacement)

        // The explainer aims with the same reticle; nothing else may.
        scene.setColorAimingEnabled(missionPhase == .howItWorks && howItWorksStage.isAiming)
        if missionPhase != .howItWorks { colorSensor.clear() }
    }

    // "Let's fix it!" — the board appears beside the robot.
    func beginRepair() {
        guard setAssemblyStage(.boardPlaced, from: .intro) else { return }
        Task { await scene.placeBoard() }
    }

    // Scatters every part still missing, then starts the hunt.
    func beginPartHunt() {
        guard setAssemblyStage(.searchingForParts, from: .boardPlaced) else { return }
        Task { await scene.scatterParts(remainingParts) }
    }

    // The user found a part and tapped it: line it up with the outline next.
    func selectPart(_ entity: Entity) {
        guard let kind = entity.components[PartComponent.self]?.kind,
              setAssemblyStage(.capturingPart, from: .searchingForParts)
        else { return }

        activePart = kind
        activePartEntity = entity
        scene.setCaptureTarget(entity)
    }

    // The part matched the outline: into the backpack it goes.
    func collectActivePart() {
        guard assemblyStage == .capturingPart, let kind = activePart else { return }

        if let entity = activePartEntity {
            scene.removePart(entity)
        }
        collectedParts.append(kind)

        let isLastPart = collectedParts.count == PartKind.allCases.count
        endCapture(returningTo: isLastPart ? .partsCollected : .searchingForParts)
    }

    // The user backed out of a capture; the part stays where it is.
    func cancelCapture() {
        guard assemblyStage == .capturingPart else { return }
        endCapture(returningTo: .searchingForParts)
    }

    private func endCapture(returningTo stage: AssemblyStage) {
        scene.setCaptureTarget(nil)
        activePart = nil
        activePartEntity = nil
        _ = setAssemblyStage(stage, from: .capturingPart)
    }

    private var remainingParts: [PartKind] {
        PartKind.allCases.filter { !collectedParts.contains($0) }
    }

    // Refuses any transition that does not start from the stage it expects.
    @discardableResult
    private func setAssemblyStage(_ stage: AssemblyStage, from expected: AssemblyStage) -> Bool {
        guard missionPhase == .assembly, assemblyStage == expected else { return false }

        assemblyStage = stage
        scene.setPartHuntEnabled(stage.isHuntingParts)
        return true
    }

    // MARK: - How It Works flow

    // The user aimed at a colour and tapped: freeze it and drop the sensor there.
    func lockSurface() {
        guard let transform = scene.readings.reticle.surfaceTransform,
              let arView = session.arView
        else { return }

        lockedRGB = liveRGB
        let pixelBuffer = session.currentPixelBuffer

        guard setHowItWorksStage(.surfaceLocked, from: .aiming) else { return }

        Task {
            do {
                try await colorSensor.place(at: transform, pixelBuffer: pixelBuffer, in: arView)
            } catch {
                print("MissionViewModel: failed to place the colour sensor - \(error)")
            }
        }
    }

    // "Take a closer look" — zoom in and start the five-step explanation.
    func enterExplain() {
        guard setHowItWorksStage(.explaining, from: .surfaceLocked) else { return }

        explainStep = 1
        hasZoomed = false
        hasRotated = false
        showsGestureTips = true

        colorSensor.setZoom(ColorSensorConfig.explainZoom)

        Task {
            await colorSensor.showLightPath(reflectedColor: lockedRGB)
            await colorSensor.loadStepTimelines()
            colorSensor.applyExplainStep(explainStep)
        }
    }

    func nextExplainStep() {
        guard howItWorksStage == .explaining, !isLastExplainStep else { return }
        explainStep += 1
        colorSensor.applyExplainStep(explainStep)
    }

    func prevExplainStep() {
        guard howItWorksStage == .explaining, !isFirstExplainStep else { return }
        explainStep -= 1
        colorSensor.applyExplainStep(explainStep)
    }

    // Drops the sensor and goes back to aiming at a fresh colour.
    func resetHowItWorks() {
        guard missionPhase == .howItWorks else { return }

        colorSensor.clear()
        lockedRGB = RGBReading()
        explainStep = 1
        showsGestureTips = false
        howItWorksStage = .aiming
        scene.setColorAimingEnabled(true)
    }

    // Refuses any transition that does not start from the stage it expects.
    @discardableResult
    private func setHowItWorksStage(_ stage: HowItWorksStage, from expected: HowItWorksStage) -> Bool {
        guard missionPhase == .howItWorks, howItWorksStage == expected else { return false }

        howItWorksStage = stage
        scene.setColorAimingEnabled(stage.isAiming)
        return true
    }

    // MARK: - Tap routing

    // Decides what a tap on the camera means in the current phase.
    func handleWorldTap(at point: CGPoint) {
        if missionPhase.allowsPlacement {
            Task { await placeRobot() }
            return
        }

        if missionPhase == .howItWorks {
            guard howItWorksStage.isAiming else { return }
            lockSurface()
            return
        }

        guard assemblyStage == .searchingForParts, let part = scene.part(at: point) else { return }
        selectPart(part)
    }

    // The robot landing is what ends calibration.
    private func placeRobot() async {
        guard missionPhase.allowsPlacement, !isRobotPlaced, await scene.placeRobot() else { return }

        isRobotPlaced = true
        session.isTrackingPlanes = false
        advanceMissionPhase()
    }
}
