//
//  ARViewContainer.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import SwiftUI
import ARKit
import RealityKit

struct ARViewContainer: UIViewRepresentable {
    let viewModel: MissionViewModel
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        viewModel.configureSession(for: arView)
        
        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        arView.addGestureRecognizer(tapGesture)
        
        addCoachingOverlay(to: arView, coordinator: context.coordinator)
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {
        // Intentionally empty. All state flows one-way: ARSession -> ViewModel -> SwiftUI.
        // We don't push SwiftUI state back into the ARView here to avoid feedback loops.
    }

    // State to leave AR View if going into story/end story phase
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
    
    final class Coordinator: NSObject {
        let viewModel: MissionViewModel
        weak var coachingOverlay: ARCoachingOverlayView?
        
        init(viewModel: MissionViewModel) {
            self.viewModel = viewModel
        }
        
        @objc func handleTap(_ sender: UITapGestureRecognizer) {
            if coachingOverlay?.isActive == true { return }

            Task { await viewModel.placeRobotAtReticle() }
        }
    }
}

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
