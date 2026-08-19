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
    private(set) var storyPage: Int = 0

    /// Sub-state within `.story`: the opening scene plays before the pages.
    private(set) var isStoryScenePlaying = true
    private(set) var greetingPage: Int = 0
    private(set) var assemblyStage: AssemblyStage = .intro
    private(set) var howItWorksStage: HowItWorksStage = .aiming
    private(set) var isRobotPlaced: Bool = false
    private(set) var isRobotVisionActive: Bool = false
    private(set) var isBoardIntroPlaying: Bool = false
    private(set) var collectedParts: [PartKind] = []
    private(set) var assembledParts: Set<PartKind> = []

    /// The robot's asides, waiting their turn: the chips becoming the one
    /// filter, and the filter meeting the photodiode it belongs on.
    private(set) var pendingAsides: [AssemblyAside] = []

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
        scene.onSensorZoom = { [weak self] in self?.hasZoomed = true }
        scene.onSensorRotate = { [weak self] in self?.hasRotated = true }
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

    var currentStoryLine: String { StoryScript.pages[storyPage] }

    // The robot's greeting, shown between the landing and the repair.
    var currentGreetingLine: String { GreetingScript.pages[greetingPage] }
    var isLastGreetingPage: Bool { greetingPage == GreetingScript.pages.count - 1 }

    // The robot pulses while something is asking for a tap on it: its greeting's
    // last page, and every card asking the user to look through its eyes again.
    private var wantsTapPrompt: Bool {
        guard isRobotPlaced, !isRobotVisionActive else { return false }

        if currentAside?.awaitsRobotTap == true { return true }
        return missionPhase == .calibration && isLastGreetingPage
    }

    // What the sensor can do with the parts it has — the assembly is the only
    // phase where that changes; before it, the robot is simply colour-blind.
    private var robotVisionMode: RobotVisionMode {
        missionPhase == .assembly ? RobotVisionMode(assembledParts: assembledParts) : .colorBlind
    }

    // What the robot says about that, on the same terms: only during assembly.
    var robotVisionLine: String? {
        missionPhase == .assembly ? RobotVisionScript.line(for: assembledParts) : nil
    }

    var collectedComponentCount: Int { collectedParts.count }

    // The card the robot is showing right now, if it is showing one.
    var currentAside: AssemblyAside? { pendingAsides.first }

    var showsToolbox: Bool {
        // The phase is what carries it: a skip out of an unfinished repair
        // leaves the stage where it was, and the bar would follow into the
        // explainer.
        missionPhase == .assembly
            && assemblyStage >= .searchingForParts
            && assemblyStage != .capturingPart
            && assemblyStage != .inspectingPart
            && currentAside == nil && !isAssemblyComplete
    }

    // Drag-and-drop onto the board opens up as soon as there is a part in hand,
    // and stays open until the hunt is running out a capture.
    var isAssemblyEnabled: Bool {
        currentAside == nil
            && (assemblyStage == .searchingForParts || assemblyStage == .partsCollected)
    }
    var isAssemblyComplete: Bool { assembledParts.count == PartKind.allCases.count }

    // The sensor is whole: it floats up off the board to be turned over, and
    // the phase ends on its own button rather than on the last part landing.
    var isInspectingSensor: Bool {
        missionPhase == .assembly && isAssemblyComplete && currentAside == nil
    }

    // Where to show the "Assemble Here!" hint, tracked from the board's own anchor.
    var assembleHint: BoardHintReading { scene.readings.boardHint }

    // nil once the part is on screen — there is nothing left to point at.
    var partTurnHint: TurnHint? {
        let gaze = scene.readings.partGaze
        guard gaze.isPartPresent, !gaze.isOnScreen else { return nil }
        return gaze.yawDelta > 0 ? .left : .right
    }

    // Where the marker asking for a tap sits on screen.
    var tapPrompt: TapPromptReading { scene.readings.tapPrompt }

    var partCapture: PartCaptureReading { scene.readings.partCapture }
    var isCaptureComplete: Bool { partCapture.isComplete }

    // MARK: - Score

    /// The idle bed: from the first tap through the story until the hunt's own
    /// theme takes over on the quest's Start. Runs under the rest of the story,
    /// the landing and the greeting, and the board's introduction.
    var isIdleMusicPlaying: Bool {
        switch missionPhase {
        case .story: !isStoryScenePlaying && storyPage > 0
        case .calibration: true
        case .assembly: assemblyStage < .searchingForParts
        default: false
        }
    }

    /// The hunt's theme: from the quest's Start until the finished sensor hands
    /// over to How It Works. Runs through the capture, the robot's cards and the
    /// last parts going onto the board — the repair is one beat to its end.
    var isHuntMusicPlaying: Bool {
        missionPhase == .assembly && assemblyStage >= .searchingForParts
    }

    /// The explainer's theme. The phase opens on aiming and ends on the last
    /// step's Continue, so the phase itself is exactly the window.
    var isExplainerMusicPlaying: Bool { missionPhase == .howItWorks }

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
        syncPlaneDetection()
    }

    // Clears the placed entities and restarts at calibration.
    func resetCalibration() {
        guard let arView = session.arView else { return }

        scene.clear()
        colorSensor.clear()
        isRobotPlaced = false
        isRobotVisionActive = false
        isBoardIntroPlaying = false
        greetingPage = 0
        assemblyStage = .intro
        howItWorksStage = .aiming
        lockedRGB = RGBReading()
        explainStep = 1
        showsGestureTips = false
        collectedParts = []
        assembledParts = []
        pendingAsides = []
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

    // The opening scene is over — or the user skipped it — so the pages begin.
    func endStoryScene() {
        guard missionPhase == .story, isStoryScenePlaying else { return }
        isStoryScenePlaying = false
    }

    // The story's last page hands over to calibration.
    func advanceStory() {
        guard storyPage + 1 < StoryScript.pages.count else {
            advanceMissionPhase()
            return
        }
        storyPage += 1
    }

    // The greeting's last page is what ends calibration.
    func advanceGreeting() {
        guard missionPhase == .calibration, isRobotPlaced else { return }
        guard !isLastGreetingPage else {
            advanceMissionPhase()
            return
        }
        greetingPage += 1
        syncTapPrompt()
    }

    /// Debug only: leaves the repair for the explainer, from whatever stage it
    /// has reached. The queue is emptied first — an aside left in it would take
    /// every tap in How It Works, including the one that locks the colour.
    func debugSkipToHowItWorks() {
        #if DEBUG
        guard missionPhase == .assembly else { return }

        pendingAsides = []
        // Puts the pair back down if a card had lifted it; a no-op otherwise.
        scene.settleSensorCore()
        advanceMissionPhase()
        #endif
    }

    // MARK: - Robot vision

    // Tapping the robot shows the world through its broken colour sensor.
    func enterRobotVision() {
        guard isRobotPlaced, !isRobotVisionActive else { return }

        SFX.play(.robotPulse)
        isRobotVisionActive = true
        scene.setRobotVision(robotVisionMode)
        // Order matters: the prompt is gated on the robot, so it goes off first.
        syncTapPrompt()
        scene.setRobotHidden(true)
    }

    func exitRobotVision() {
        guard isRobotVisionActive else { return }

        isRobotVisionActive = false
        scene.setRobotVision(nil)
        scene.setRobotHidden(false)

        // The card that sent the user in is answered by coming back out.
        if currentAside?.awaitsRobotTap == true {
            dismissAside()
            return
        }

        syncTapPrompt()
        // Seeing what the robot sees is what the greeting was asking for, so
        // coming back from it is what hands calibration over.
        advanceGreeting()
    }

    func advanceMissionPhase() {
        guard let next = missionPhase.next else { return }
        missionPhase = next
        scene.setPlacementEnabled(missionPhase.allowsPlacement)
        syncTapPrompt()

        // Leaving assembly puts the sensor back down, and its tips away with it.
        showsGestureTips = false
        syncSensorInspection()

        // The explainer aims with the same reticle; nothing else may.
        scene.setColorAimingEnabled(missionPhase == .howItWorks && howItWorksStage.isAiming)
        syncPlaneDetection()
        if missionPhase != .howItWorks { colorSensor.clear() }
    }

    // "Let's fix it!" — the board appears beside the robot and presents itself.
    func beginRepair() {
        guard setAssemblyStage(.boardPlaced, from: .intro) else { return }

        isBoardIntroPlaying = true
        Task {
            await scene.placeBoard()
            await scene.playBoardFocus()
            // A reset mid-flight has already cleared this; don't step on it.
            guard assemblyStage == .boardPlaced else { return }
            isBoardIntroPlaying = false
        }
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

    // The part matched the outline: into the toolbox it goes.
    func collectActivePart() {
        guard assemblyStage == .capturingPart, let kind = activePart else { return }

        if let entity = activePartEntity {
            scene.removePart(entity)
        }
        collectedParts.append(kind)
        SFX.play(.componentCollected)

        // The part stays named while the robot explains it, so `activePart` is
        // deliberately kept — only the entity and the capture target go.
        activePartEntity = nil
        scene.setCaptureTarget(nil)
        _ = setAssemblyStage(.inspectingPart, from: .capturingPart)
    }

    // The explanation card's Continue: back to the hunt, unless that was the last part.
    func dismissPartInspection() {
        guard assemblyStage == .inspectingPart else { return }

        activePart = nil
        let isDone = collectedParts.count == PartKind.allCases.count
        _ = setAssemblyStage(isDone ? .partsCollected : .searchingForParts, from: .inspectingPart)
    }

    // Dragged out of the toolbox and dropped: assembles onto the board if the
    // drop landed there, and stays put in the toolbox otherwise.
    @discardableResult
    func attemptAssemble(_ kind: PartKind, at point: CGPoint) -> Bool {
        guard isAssemblyEnabled,
              collectedParts.contains(kind),
              !assembledParts.contains(kind),
              scene.isBoard(at: point)
        else { return false }

        assembledParts.insert(kind)
        SFX.play(.componentPlaced)
        syncBoardHint()

        // The last chip in turns all four into the one filter they really are,
        // so it drops in as the filter rather than as itself.
        if PartKind.filterChips.contains(kind), assembledParts.isSuperset(of: PartKind.filterChips) {
            scene.showBayerFilter()
            enqueueAside(.bayerFilter)
        } else {
            scene.assemblePart(kind)
        }

        // The filter belongs on the photodiode, so the two together are the
        // moment worth stopping for — whichever of them lands last. Both asides
        // can be raised by the one drop, and then they queue up.
        if isSensorCorePart(kind), isSensorCoreAssembled {
            enqueueAside(.sensorCore)
        }

        // Last, so the robot finishes talking about the part before asking to
        // be looked through: every drop changes what its sensor can see.
        enqueueAside(.checkVision(isFirst: assembledParts.count == 1))
        syncSensorInspection()
        return true
    }

    // "Continue" on an aside: whatever it put in the air comes back down, and
    // the next card takes its place — the hunt resumes once there is none.
    func dismissAside() {
        guard !pendingAsides.isEmpty else { return }

        if pendingAsides.removeFirst() == .sensorCore {
            scene.settleSensorCore()
        }
        if let next = pendingAsides.first { beginAside(next) }
        syncTapPrompt()
        // The last card off is what lets the finished sensor come up.
        syncSensorInspection()
    }

    private func enqueueAside(_ aside: AssemblyAside) {
        pendingAsides.append(aside)
        if pendingAsides.count == 1 {
            beginAside(aside)
            syncTapPrompt()
        }
    }

    // The scene side of an aside runs as its card reaches the front, not as it
    // is queued, so the pair lifts under the card that talks about it.
    private func beginAside(_ aside: AssemblyAside) {
        guard aside == .sensorCore else { return }
        scene.floatSensorCore()
    }

    // Only these drops can complete the core, so only these can raise the aside.
    private func isSensorCorePart(_ kind: PartKind) -> Bool {
        kind == .photodiode || PartKind.filterChips.contains(kind)
    }

    private var isSensorCoreAssembled: Bool {
        assembledParts.contains(.photodiode) && assembledParts.isSuperset(of: PartKind.filterChips)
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
        syncBoardHint()
        return true
    }

    // The hint disappears the moment the board has its first part, or once
    // dragging closes back up (mid-capture, or before the hunt has started).
    // It comes back for the finished sensor, which the Finish button tracks.
    private func syncBoardHint() {
        scene.setBoardHintEnabled((isAssemblyEnabled && assembledParts.isEmpty) || isInspectingSensor)
    }

    // The single point where the finished sensor's lift and gestures are
    // switched, and where its tips are asked for the first time.
    private func syncSensorInspection() {
        scene.setSensorInspectionEnabled(isInspectingSensor)
        syncBoardHint()

        guard isInspectingSensor, !showsGestureTips else { return }
        hasZoomed = false
        hasRotated = false
        showsGestureTips = true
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

        // The explainer's own sensor is the one on screen from here on.
        scene.setAssemblyHidden(true)

        Task {
            do {
                try await colorSensor.place(at: transform, pixelBuffer: pixelBuffer, in: arView)
                SFX.play(.colorSensorLocked)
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

    /// "Attach sensor" — the workboard goes, and the robot comes over to fit
    /// the sensor it has been waiting for. Its animation is what ends the
    /// phase, so the ending waits for it rather than cutting over the top.
    func attachSensor() {
        guard setHowItWorksStage(.attaching, from: .explaining) else { return }

        // The explainer's own sensor has had its say, and a second one hanging
        // on the wall while the robot works reads as a bug.
        colorSensor.clear()
        scene.removeBoard()

        Task {
            let duration = await scene.playRobotAssembly()
            try? await Task.sleep(for: .seconds(duration))
            // A reset mid-flight has already left the phase; don't step on it.
            guard missionPhase == .howItWorks, howItWorksStage == .attaching else { return }
            advanceMissionPhase()
        }
    }

    // Drops the sensor and goes back to aiming at a fresh colour.
    func resetHowItWorks() {
        guard missionPhase == .howItWorks else { return }

        colorSensor.clear()
        scene.setAssemblyHidden(false)
        lockedRGB = RGBReading()
        explainStep = 1
        showsGestureTips = false
        howItWorksStage = .aiming
        scene.setColorAimingEnabled(true)
        syncPlaneDetection()
    }

    // Refuses any transition that does not start from the stage it expects.
    @discardableResult
    private func setHowItWorksStage(_ stage: HowItWorksStage, from expected: HowItWorksStage) -> Bool {
        guard missionPhase == .howItWorks, howItWorksStage == expected else { return false }

        howItWorksStage = stage
        scene.setColorAimingEnabled(stage.isAiming)
        syncPlaneDetection()
        return true
    }

    // MARK: - Tap routing

    // Decides what a tap on the camera means in the current phase.
    func handleWorldTap(at point: CGPoint) {
        // The visor owns the screen; only its Back button leaves.
        guard !isRobotVisionActive else { return }

        // Likewise the robot's asides: a tap behind one must not start a
        // capture. A card asking to be tapped is the exception, and only for
        // the robot itself.
        if let aside = currentAside {
            guard aside.awaitsRobotTap, scene.isRobot(at: point) else { return }
            enterRobotVision()
            return
        }

        if missionPhase.allowsPlacement, !isRobotPlaced {
            Task { await placeRobot() }
            return
        }

        // The robot is tappable from the moment it lands, in every AR phase but
        // How It Works — its visor has no place in the explainer.
        if isRobotPlaced, missionPhase != .howItWorks, scene.isRobot(at: point) {
            enterRobotVision()
            return
        }

        if missionPhase.allowsPlacement { return }

        if missionPhase == .howItWorks {
            guard howItWorksStage.isAiming else { return }
            lockSurface()
            return
        }

        guard assemblyStage == .searchingForParts, let part = scene.part(at: point) else { return }
        selectPart(part)
    }

    // The robot landing hands calibration over to its greeting.
    private func placeRobot() async {
        guard missionPhase.allowsPlacement, !isRobotPlaced, await scene.placeRobot() else { return }

        isRobotPlaced = true
        SFX.play(.robotSpawn)
        session.isTrackingPlanes = false
        // Placement is done, so the reticle leaves and a second tap can't re-place.
        scene.setPlacementEnabled(false)
        syncPlaneDetection()
        syncTapPrompt()
    }

    // The single point where the greeting's pulse is switched.
    private func syncTapPrompt() {
        scene.setTapPromptEnabled(wantsTapPrompt)
    }

    /// The single point where ARKit's plane detection is switched. It runs only
    /// where the reticle raycasts — landing the robot, and aiming at a colour —
    /// so the assembly, the longest phase, carries none of its cost.
    private func syncPlaneDetection() {
        let isAimingAtColor = missionPhase == .howItWorks && howItWorksStage.isAiming
        session.setPlaneDetectionEnabled(!isRobotPlaced || isAimingAtColor)
    }
}
