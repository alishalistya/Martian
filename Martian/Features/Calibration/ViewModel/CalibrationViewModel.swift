//
//  CalibrationViewModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import Foundation
import ARKit
import RealityKit

@Observable
final class CalibrationViewModel: NSObject {

    private(set) var detectedPlaneCount: Int = 0
    private(set) var isStationPlaced: Bool = false
    private(set) var isAssemblyOverlayBoxPlaced: Bool = false
    private(set) var isCoachingActive: Bool = false
    private(set) var collectedComponentCount: Int = 0

    private(set) var isSessionRunning: Bool = false

    /// Written by `ReticleRaycastSystem` on the render loop, read here.
    private let placementState = PlacementState()

    var isReticleValid: Bool { placementState.reticle.isValid }
    var isPlacementAllowed: Bool { placementState.reticle.isPlacementAllowed }

    var phase: CalibrationPhase {
        if isStationPlaced { return .placed }
        guard isSessionRunning else { return .initializing }
        if isReticleValid || detectedPlaneCount > 0 { return .aiming }
        return .searchingForSurface
    }

    // MARK: - Scene

    private weak var arView: ARView?

    /// The placed robot gets its own world anchor.
    private var placementAnchor: AnchorEntity?

    private let entityFactory: EntityFactory

    init(entityFactory: EntityFactory = PlaceholderEntityFactory()) {
        self.entityFactory = entityFactory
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
                isCoachingActive: isCoachingActive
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
        RobotEntity.loopIdleAnimation(on: robot)

        isStationPlaced = true

        updatePlacementSession { $0.isPlacementEnabled = false }
        placementState.reticle = .unavailable
        removeReticles(from: arView)
    }

    /// Yaws the robot to face the camera at placement time, keeping it upright.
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
            // Each robot sits under its own world anchor, which goes with it.
            (robot.anchor ?? robot).removeFromParent()
        }
    }
}

// MARK: - ARSessionDelegate

extension CalibrationViewModel: ARSessionDelegate {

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
