//
//  CalibrationViewModel.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import Foundation
import ARKit
import RealityKit
import Combine

@Observable
final class CalibrationViewModel: NSObject {
    private(set) var phase: CalibrationPhase = .initializing
    private(set) var detectedPlaneCount: Int = 0
    private(set) var isStationPlaced: Bool = false
    
    private(set) var isReticleValid: Bool = false
    private(set) var isPlacementAllowed: Bool = false
    
    private(set) var isAssemblyOverlayBoxPlaced: Bool = false
    private(set) var isCoachingActive: Bool = false
    
    private(set) var collectedComponentCount: Int = 0
    
    private weak var arView: ARView?
    
    private var stationAnchor: AnchorEntity?
    
    // Reticle Setup
    private var reticleAnchor: AnchorEntity?
    private var reticleEntity: Entity?
    private var reticleUpdateSubscription: Cancellable?
    
    private var lastValidReticleTransform: simd_float4x4?
    
    private let entityFactory: EntityFactory
    
    init(entityFactory: EntityFactory = PlaceholderEntityFactory()) {
        self.entityFactory = entityFactory
        super.init()
    }
    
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
        phase = .searchingForSurface
        
        setUpReticle(in: arView)
    }
    
    func resetCalibration() {
        stationAnchor?.removeFromParent()
        stationAnchor = nil
        isStationPlaced = false
        isAssemblyOverlayBoxPlaced = false
        isReticleValid = false
        isPlacementAllowed = false
        isCoachingActive = true
        lastValidReticleTransform = nil
        detectedPlaneCount = 0
        phase = .searchingForSurface
        
        if let arView {
            configureSession(for: arView)
        }
    }
    
    func setCoachingActive(_ active: Bool) {
        isCoachingActive = active
        
        if active {
            isReticleValid = false
            isPlacementAllowed = false
            reticleEntity?.isEnabled = false
        }
    }
    
    private func setUpReticle(in arView: ARView) {
        tearDownReticle()
        
        let anchor = AnchorEntity(world: matrix_identity_float4x4)
        let reticle = entityFactory.makeReticle()
        reticle.isEnabled = false // hidden until the first valid hit
        anchor.addChild(reticle)
        arView.scene.addAnchor(anchor)
        
        reticleAnchor = anchor
        reticleEntity = reticle
        
        reticleUpdateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.updateReticle()
        }
    }
    
    private func updateReticle() {
        guard !isStationPlaced, !isCoachingActive, let arView, let reticleEntity else { return }
        
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        
        if let result = raycastResult(from: arView, at: center, alignment: .horizontal) {
            apply(result, isPlacementAllowed: true, to: reticleEntity)
        } else if let result = raycastResult(from: arView, at: center, alignment: .vertical) {
            apply(result, isPlacementAllowed: false, to: reticleEntity)
        } else {
            isReticleValid = false
            isPlacementAllowed = false
            reticleEntity.isEnabled = false
        }
        
        if isReticleValid, phase != .placed {
            phase = .aiming
        }
    }
    
    private func raycastResult(
        from arView: ARView,
        at point: CGPoint,
        alignment: ARRaycastQuery.TargetAlignment
    ) -> ARRaycastResult? {
        guard let query = arView.makeRaycastQuery(from: point, allowing: .estimatedPlane, alignment: alignment) else {
            return nil
        }
        return arView.session.raycast(query).first
    }
    
    private func apply(_ result: ARRaycastResult, isPlacementAllowed allowed: Bool, to reticle: Entity) {
        reticle.transform = Transform(matrix: result.worldTransform)
        reticle.isEnabled = true
        isReticleValid = true
        lastValidReticleTransform = result.worldTransform
        
        if isPlacementAllowed != allowed {
            entityFactory.updateReticleAppearance(reticle, isPlacementAllowed: allowed)
        }
        isPlacementAllowed = allowed
    }
    
    private func tearDownReticle() {
        reticleUpdateSubscription?.cancel()
        reticleUpdateSubscription = nil
        reticleAnchor?.removeFromParent()
        reticleAnchor = nil
        reticleEntity = nil
    }
    
    func placeRobotAtOverlay() async {
        guard
            !isStationPlaced,
            isReticleValid,
            isPlacementAllowed,
            let transform = lastValidReticleTransform,
            let arView
        else { return }

        let anchor = AnchorEntity(world: transform)
        let robot = await entityFactory.makeRobot()
        robot.position = .zero
        anchor.addChild(robot)
        
        arView.scene.addAnchor(anchor)
        stationAnchor = anchor
        
        isStationPlaced = true
        phase = .placed
        tearDownReticle()
    }
    
//    func spawnAssemblyOverlayBox() {
//        guard isStationPlaced, !isAssemblyOverlayBoxPlaced, let anchor = stationAnchor else { return }
//        
//        let assemblyOverlay = entityFactory.makeAssemblyOverlayBox()
//        assemblyOverlay.position = SIMD3<Float>(0, 0.05, CalibrationConfig.assemblyOverlayOffsetFromRobot)
//        anchor.addChild(assemblyOverlay)
//        
//        isAssemblyOverlayBoxPlaced = true
//    }
}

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
            
            if usablePlanes.isEmpty {
                self.phase = .searchingForSurface
            } else if self.phase == .searchingForSurface {
                self.phase = .aiming
            }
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
