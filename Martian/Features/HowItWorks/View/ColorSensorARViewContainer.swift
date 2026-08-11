//
//  ColorSensorARViewContainer.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit
import SwiftUI

// wrap ARView (punya UIKit) to SwiftUI
struct ColorSensorARViewContainer: UIViewRepresentable {
    @ObservedObject var viewModel: ColorSensorViewModel
    private let sessionService = ARSessionService()

    func makeUIView(context: Context) -> ARView {
        ECSBootstrap.registerAll()
        let arView = ARView(frame: .zero)
        arView.session.delegate = context.coordinator
        sessionService.start(on: arView, planeDetection: [.horizontal, .vertical])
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
        let viewModel: ColorSensorViewModel

        init(viewModel: ColorSensorViewModel) {
            self.viewModel = viewModel
        }

        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            viewModel.onFrameUpdate(frame.capturedImage)
        }
    }
}
