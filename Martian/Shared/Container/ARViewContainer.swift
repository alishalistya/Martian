//
//  ARViewContainer.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//  Hosts the ARView. Owns no AR logic — it forwards taps and coaching to the
//  view model, and never pushes SwiftUI state back into the view.
//

import SwiftUI
import ARKit
import RealityKit

struct ARViewContainer: UIViewRepresentable {
    let viewModel: MissionViewModel

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        viewModel.startAR(in: arView)

        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        arView.addGestureRecognizer(tapGesture)

        addCoachingOverlay(to: arView, coordinator: context.coordinator)

        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) { }

    // Pauses the session when the mission leaves its AR phases.
    static func dismantleUIView(_ uiView: ARView, coordinator: Coordinator) {
        uiView.session.pause()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    private func addCoachingOverlay(to arView: ARView, coordinator: Coordinator) {
        let coachingOverlay = ARCoachingOverlayView()
        coachingOverlay.session = arView.session
        coachingOverlay.delegate = coordinator
        coachingOverlay.goal = .horizontalPlane
        coachingOverlay.activatesAutomatically = true
        coachingOverlay.translatesAutoresizingMaskIntoConstraints = false

        arView.addSubview(coachingOverlay)
        NSLayoutConstraint.activate([
            coachingOverlay.topAnchor.constraint(equalTo: arView.topAnchor),
            coachingOverlay.bottomAnchor.constraint(equalTo: arView.bottomAnchor),
            coachingOverlay.leadingAnchor.constraint(equalTo: arView.leadingAnchor),
            coachingOverlay.trailingAnchor.constraint(equalTo: arView.trailingAnchor)
        ])

        coordinator.coachingOverlay = coachingOverlay
    }

    @MainActor
    final class Coordinator: NSObject {
        let viewModel: MissionViewModel
        weak var coachingOverlay: ARCoachingOverlayView?

        init(viewModel: MissionViewModel) {
            self.viewModel = viewModel
        }

        @objc func handleTap(_ sender: UITapGestureRecognizer) {
            guard coachingOverlay?.isActive != true, let arView = sender.view else { return }

            viewModel.handleWorldTap(at: sender.location(in: arView))
        }
    }
}

// MARK: - ARCoachingOverlayViewDelegate

extension ARViewContainer.Coordinator: ARCoachingOverlayViewDelegate {

    func coachingOverlayViewWillActivate(_ coachingOverlayView: ARCoachingOverlayView) {
        viewModel.setCoachingActive(true)
    }

    func coachingOverlayViewDidDeactivate(_ coachingOverlayView: ARCoachingOverlayView) {
        viewModel.setCoachingActive(false)
    }

    func coachingOverlayViewDidRequestSessionReset(_ coachingOverlayView: ARCoachingOverlayView) {
        viewModel.resetCalibration()
    }
}
