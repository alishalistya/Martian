//
//  ColorSensorViewModel.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import Combine
import RealityKit

final class ColorSensorViewModel: ObservableObject {
    @Published var liveRGB = RGBReading()
    @Published var lockedRGB = RGBReading()
    @Published var state: SensorState = .aiming
    @Published var explainStep = 1
    @Published var zoomPercent: Int = 100

    let sensorDistance: Float = 0.04 // 4 cm
    private var latestPixelBuffer: CVPixelBuffer?

    private var lockedTransform: simd_float4x4?
    private var lightPath: LightPathEntities?

    private let reticleService = SurfaceReticleService(raycastTarget: .estimatedPlane,
                                                         raycastAlignment: .any)
    private let placementService = SensorPlacementService()

    private weak var arView: ARView?

    func attach(arView: ARView) {
        self.arView = arView
        let ring = ModelEntity(mesh: .generatePlane(width: 0.012, depth: 0.012),
                                materials: [RingMaterialFactory.makeRingMaterial(color: .white)])
        reticleService.start(in: arView, reticle: ring)
        placementService.onZoomChange = { [weak self] scale in
            DispatchQueue.main.async {
                self?.zoomPercent = Int((scale * 100).rounded())
            }
        }
    }

    func onFrameUpdate(_ pixelBuffer: CVPixelBuffer) {
        latestPixelBuffer = pixelBuffer
        guard state == .aiming else { return }
        let reading = ColorSamplingService.sampleCenterRGB(pixelBuffer)
        DispatchQueue.main.async { self.liveRGB = reading }
    }

    func lockSurface() {
        guard let arView = arView, let transform = reticleService.currentTransform else {
            print("Surface not detected")
            return
        }
        lockedTransform = transform
        lockedRGB = liveRGB
        state = .surfaceLocked
        reticleService.pause()
        Task {
            do {
                try await placementService
                    .place(
                        color: lockedRGB,
                        sensorDistance: sensorDistance,
                        at: transform,
                        pixelBuffer: latestPixelBuffer,
                        in: arView
                    )
            } catch {
                print(error)
            }
        }
    }

    func reset() {
        if let arView = arView {
            placementService.remove(from: arView)
        }
        lockedTransform = nil
        lightPath = nil
        explainStep = 0
        state = .aiming
        reticleService.resume()
    }

    func enterExplain() {
        guard state == .surfaceLocked else { return }
        lightPath = placementService.showLightPath(reflectedColor: lockedRGB, sensorDistance: sensorDistance)
        placementService.setZoom(5)
        explainStep = 1
        updateStepVisibility()
        state = .explaining
    }

    func nextStep() {
        guard state == .explaining else { return }
        explainStep = min(explainStep + 1, ExplainStepLibrary.steps.count)
        updateStepVisibility()
    }

    func prevStep() {
        guard state == .explaining else { return }
        explainStep = max(explainStep - 1, 1)
        updateStepVisibility()
    }

    var currentExplainStep: ExplainStepContent {
        ExplainStepLibrary.steps[explainStep - 1]
    }
    
    private func updateStepVisibility() {
        lightPath?.incidentRay.isEnabled = explainStep >= 1
        lightPath?.readingSpot.isEnabled = explainStep >= 2
        lightPath?.reflectedRay.isEnabled = explainStep >= 3
    }
}
