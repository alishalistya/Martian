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
    @ObservedObject var viewModel: ARSceneViewModel
    private let sessionService = ARSessionService()

    func makeUIView(context: Context) -> ARView {
        ECSBootstrap.registerAll()
        let arView = ARView(frame: .zero)
        arView.session.delegate = context.coordinator
        sessionService.start(on: arView)
        viewModel.attach(arView: arView)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {}

    static func dismantleUIView(_ uiView: ARView, coordinator: Coordinator) {
        uiView.session.pause()
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    final class Coordinator: NSObject, ARSessionDelegate {
        let viewModel: ARSceneViewModel
        weak var arView: ARView?

        init(viewModel: ARSceneViewModel) {
            self.viewModel = viewModel
        }

        func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
            guard !viewModel.isFloorDetected else { return }
            for anchor in anchors {
                if let plane = anchor as? ARPlaneAnchor, plane.classification == .floor {
                    viewModel.onFloorDetected(transform: plane.transform)
                    break
                }
            }
        }
    }
}
