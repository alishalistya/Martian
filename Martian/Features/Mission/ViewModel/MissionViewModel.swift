//
//  MissionViewModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//  Backs the whole mission, not a single phase: it owns the ARSession for the
//  lifetime of the screen so phases can swap overlays without restarting it.
//

import Foundation
import ARKit
import RealityKit

@Observable
final class MissionViewModel: NSObject {

    private(set) var detectedPlaneCount: Int = 0
    private(set) var isStationPlaced: Bool = false
    private(set) var isAssemblyOverlayBoxPlaced: Bool = false
    private(set) var isCoachingActive: Bool = false
    private(set) var collectedComponentCount: Int = 0

    private(set) var isSessionRunning: Bool = false

    private let placementState = PlacementState()

    var isReticleValid: Bool { placementState.reticle.isValid }
    var isPlacementAllowed: Bool { placementState.reticle.isPlacementAllowed }

    // Start from .story state
    private(set) var missionPhase: MissionPhase = .story

    // Function to move the mission phase
    func advanceMissionPhase() {
        guard let next = missionPhase.next else { return }
        missionPhase = next
        syncPlacementEnabled()
    }

    private func syncPlacementEnabled() {
        updatePlacementSession { $0.isPlacementEnabled = missionPhase.allowsPlacement }

        if !missionPhase.allowsPlacement {
            placementState.reticle = .unavailable
        }
    }

    var phase: CalibrationPhase {
        if isStationPlaced { return .placed }
        guard isSessionRunning else { return .initializing }
        if isReticleValid || detectedPlaneCount > 0 { return .aiming }
        return .searchingForSurface
    }

    // MARK: - Scene
    
    private weak var arView: ARView?

    private var placementAnchor: AnchorEntity?

    private let entityFactory: EntityFactory

    init(
        entityFactory: EntityFactory = PlaceholderEntityFactory(),
        startingPhase: MissionPhase = .story
    ) {
        self.entityFactory = entityFactory
        #if DEBUG
        self.missionPhase = MissionPhase.debugOverride ?? startingPhase
        #else
        self.missionPhase = startingPhase
        #endif
        super.init()
    }

    // MARK: - Session lifecycle
    
    func configureSession(for arView: ARView) {
        self.arView = arView
        arView.session.delegate = self
        arView.automaticallyConfigureSession = false

        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal, .vertical]
        configuration.environmentTexturing = .automatic

        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            configuration.sceneReconstruction = .mesh
        }

        arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])

        setUpPlacementScene(in: arView)
        isSessionRunning = true
    }

    func resetCalibration() {
        guard let arView else { return }

        removePlacedRobots(from: arView)

        isStationPlaced = false
        isAssemblyOverlayBoxPlaced = false
        isCoachingActive = true
        detectedPlaneCount = 0
        isSessionRunning = false
        placementState.reticle = .unavailable
        
        missionPhase = .calibration

        configureSession(for: arView)
    }

    func setCoachingActive(_ active: Bool) {
        isCoachingActive = active
        updatePlacementSession { $0.isCoachingActive = active }

        if active {
            placementState.reticle = .unavailable
        }
    }

    // MARK: - Scene setup
    
    private func setUpPlacementScene(in arView: ARView) {
        placementAnchor?.removeFromParent()

        let anchor = AnchorEntity(world: matrix_identity_float4x4)
        anchor.name = "PlacementSession"
        anchor.components.set(
            ARPlacementSessionComponent(
                arView: arView,
                state: placementState,
                isCoachingActive: isCoachingActive,
                isPlacementEnabled: missionPhase.allowsPlacement
            )
        )

        let reticle = entityFactory.makeReticle()
        reticle.isEnabled = false // hidden until the first valid hit
        anchor.addChild(reticle)

        arView.scene.addAnchor(anchor)
        placementAnchor = anchor
    }

    private func updatePlacementSession(_ mutate: (inout ARPlacementSessionComponent) -> Void) {
        guard let anchor = placementAnchor,
              var session = anchor.components[ARPlacementSessionComponent.self]
        else { return }

        mutate(&session)
        anchor.components.set(session)
    }

    // MARK: - Placement

    func placeRobotAtReticle() async {
        guard
            missionPhase.allowsPlacement,
            !isStationPlaced,
            let transform = placementState.reticle.placementTransform,
            let arView
        else { return }

        let anchor = AnchorEntity(world: transform)
        let robot = await entityFactory.makeRobot()
        robot.position = .zero
        anchor.addChild(robot)
        arView.scene.addAnchor(anchor)
        orientRobotTowardCamera(robot, in: arView)
        entityFactory.startIdleAnimation(on: robot)

        isStationPlaced = true

        // When the robot placed, it will continue to the next mission
        advanceMissionPhase()
        removeReticles(from: arView)
    }

    // Robot faced into the camera
    private func orientRobotTowardCamera(_ robot: Entity, in arView: ARView) {
        let robotPosition = robot.position(relativeTo: nil)
        var cameraPosition = arView.cameraTransform.translation
        cameraPosition.y = robotPosition.y

        guard simd_length(cameraPosition - robotPosition) > .ulpOfOne else { return }
        robot.look(at: cameraPosition, from: robotPosition, relativeTo: nil)
        robot.orientation *= simd_quatf(angle: CalibrationConfig.robotForwardYawOffset, axis: [0, 1, 0])
    }

    // MARK: - Scene queries

    private func removeReticles(from arView: ARView) {
        let query = EntityQuery(where: .has(ReticleComponent.self))
        for reticle in Array(arView.scene.performQuery(query)) {
            reticle.removeFromParent()
        }
    }

    private func removePlacedRobots(from arView: ARView) {
        let query = EntityQuery(where: .has(RobotComponent.self))
        for robot in Array(arView.scene.performQuery(query)) {
            (robot.anchor ?? robot).removeFromParent()
        }
    }
}

// MARK: - ARSessionDelegate

extension MissionViewModel: ARSessionDelegate {

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    private func refreshPlaneCount(with session: ARSession) {
        guard let frame = session.currentFrame else { return }

        let usablePlanes = frame.anchors
            .compactMap { $0 as? ARPlaneAnchor }
            .filter { max($0.extent.x, $0.extent.z) >= CalibrationConfig.minimumPlaneExtent }

        DispatchQueue.main.async { [weak self] in
            guard let self, !self.isStationPlaced else { return }
            self.detectedPlaneCount = usablePlanes.count
        }
    }

    func session(_ session: ARSession, didFailWithError error: Error) {
        print("AR Session failed: \(error.localizedDescription)")
    }

    func sessionWasInterrupted(_ session: ARSession) {
        print("AR Session interrupted.")
    }

    func sessionInterruptionEnded(_ session: ARSession) {
        resetCalibration()
    }
}
