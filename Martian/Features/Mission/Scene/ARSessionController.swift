//
//  ARSessionController.swift
//  Martian
//
//  Owns the ARSession for the whole mission and reports tracking state.
//

import ARKit
import RealityKit

@MainActor
@Observable
final class ARSessionController: NSObject {

    private(set) var detectedPlaneCount: Int = 0
    private(set) var isRunning: Bool = false
    private(set) var isCoachingActive: Bool = false

    // Stops the plane count moving once there is nothing left to calibrate.
    var isTrackingPlanes: Bool = true

    // Called when ARKit recovers from an interruption.
    var onInterruptionEnded: (() -> Void)?

    private(set) weak var arView: ARView?

    /// The camera image right now. Read it once and use it immediately — holding
    /// onto ARKit's buffers starves the session's pool.
    var currentPixelBuffer: CVPixelBuffer? {
        arView?.session.currentFrame?.capturedImage
    }

    // Configures and runs the session on this view.
    func start(on arView: ARView) {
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
        isRunning = true
    }

    /// Clears tracking state ahead of a restart. It deliberately leaves the
    /// coaching flag alone: the overlay's delegate is its only writer, and a
    /// restart that never re-activates the overlay would strand it on forever,
    /// suspending the reticle's raycast for the rest of the session.
    func prepareForRestart() {
        isTrackingPlanes = true
        detectedPlaneCount = 0
        isRunning = false
    }

    func setCoachingActive(_ active: Bool) {
        isCoachingActive = active
    }
}

// MARK: - ARSessionDelegate

extension ARSessionController: ARSessionDelegate {

    nonisolated func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    nonisolated func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    nonisolated func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        refreshPlaneCount(with: session)
    }

    // Counts the planes big enough to stand a robot on.
    nonisolated private func refreshPlaneCount(with session: ARSession) {
        guard let frame = session.currentFrame else { return }

        let usablePlanes = frame.anchors
            .compactMap { $0 as? ARPlaneAnchor }
            .filter { max($0.extent.x, $0.extent.z) >= CalibrationConfig.minimumPlaneExtent }
            .count

        Task { @MainActor [weak self] in
            guard let self, self.isTrackingPlanes else { return }
            self.detectedPlaneCount = usablePlanes
        }
    }

    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        print("AR Session failed: \(error.localizedDescription)")
    }

    nonisolated func sessionWasInterrupted(_ session: ARSession) {
        print("AR Session interrupted.")
    }

    nonisolated func sessionInterruptionEnded(_ session: ARSession) {
        Task { @MainActor [weak self] in
            self?.onInterruptionEnded?()
        }
    }
}
