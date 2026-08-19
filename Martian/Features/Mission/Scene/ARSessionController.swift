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

    // The planes big enough to stand a robot on, kept by id so a delegate call
    // costs only the anchors it was handed.
    private var usablePlanes: Set<UUID> = []

    // Held rather than built per run, so plane detection can be switched
    // without disturbing anything else about the session.
    private let configuration = ARWorldTrackingConfiguration()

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

        configuration.planeDetection = Self.planeDetection
        configuration.environmentTexturing = .automatic

        arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
        isRunning = true
    }

    /// Plane detection is one of the session's larger costs and only the
    /// raycast needs it, so it runs where the reticle does and nowhere else.
    /// Re-running the configuration without options keeps tracking, the world
    /// map and every placed anchor — only ARKit's own plane anchors go, and
    /// nothing in the mission holds one.
    func setPlaneDetectionEnabled(_ enabled: Bool) {
        let detection: ARWorldTrackingConfiguration.PlaneDetection = enabled ? Self.planeDetection : []
        guard configuration.planeDetection != detection, let session = arView?.session else { return }

        configuration.planeDetection = detection
        session.run(configuration)
    }

    /// Clears tracking state ahead of a restart. It deliberately leaves the
    /// coaching flag alone: the overlay's delegate is its only writer, and a
    /// restart that never re-activates the overlay would strand it on forever,
    /// suspending the reticle's raycast for the rest of the session.
    func prepareForRestart() {
        isTrackingPlanes = true
        usablePlanes = []
        detectedPlaneCount = 0
        isRunning = false
    }

    private static let planeDetection: ARWorldTrackingConfiguration.PlaneDetection = [.horizontal, .vertical]

    func setCoachingActive(_ active: Bool) {
        isCoachingActive = active
    }
}

// MARK: - ARSessionDelegate

extension ARSessionController: ARSessionDelegate {

    nonisolated func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        recordPlanes(in: anchors, removing: false)
    }

    nonisolated func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        recordPlanes(in: anchors, removing: false)
    }

    nonisolated func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        recordPlanes(in: anchors, removing: true)
    }

    /// Tracks the usable planes from the anchors this call was handed, rather
    /// than re-walking every anchor in the session: these callbacks are hot, and
    /// reading `currentFrame` here would retain an `ARFrame` on each one.
    /// Reduced to plain values before the hop, so no anchor crosses actors.
    nonisolated private func recordPlanes(in anchors: [ARAnchor], removing: Bool) {
        let planes = anchors.compactMap { $0 as? ARPlaneAnchor }
        guard !planes.isEmpty else { return }

        let measured = Dictionary(
            planes.map { ($0.identifier, max($0.extent.x, $0.extent.z) >= CalibrationConfig.minimumPlaneExtent) },
            uniquingKeysWith: { _, latest in latest }
        )

        Task { @MainActor [weak self] in
            guard let self, self.isTrackingPlanes else { return }

            for (id, isUsable) in measured {
                if removing || !isUsable {
                    self.usablePlanes.remove(id)
                } else {
                    self.usablePlanes.insert(id)
                }
            }
            self.detectedPlaneCount = self.usablePlanes.count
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
