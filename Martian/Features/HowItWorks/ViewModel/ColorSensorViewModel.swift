//
//  ColorSensorViewModel.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import Combine
import RealityKit
import SwiftUI

final class ColorSensorViewModel: ObservableObject {
    @Published var liveRGB = RGBReading()
    @Published var lockedRGB = RGBReading()
    @Published var state: SensorState = .aiming
    @Published var explainStep = 1
    @Published var zoomPercent: Int = 100

    @Published var showsGestureTips = false
    @Published var hasZoomed = false
    @Published var hasRotated = false

    var showsZoomTip: Bool { showsGestureTips && !hasZoomed }
    var showsRotateTip: Bool { showsGestureTips && !hasRotated }

    let reticleColor = UIColor(Palette.accentDefault)

    let sensorDistance: Float = 0.04 // 4 cm
    private var latestPixelBuffer: CVPixelBuffer?

    private var lockedTransform: simd_float4x4?

    private let reticleService = SurfaceReticleService(raycastTarget: .estimatedPlane,
                                                         raycastAlignment: .any)
    private let placementCoordinator = SensorPlacementCoordinator()

    private var zoomSyncSubscription: Cancellable?
    private weak var arView: ARView?

    func attach(arView: ARView) {
        self.arView = arView

        placementCoordinator.onZoomGesture = { [weak self] in
            guard let self, !self.hasZoomed else { return }
            self.hasZoomed = true
        }
        placementCoordinator.onRotateGesture = { [weak self] in
            guard let self, !self.hasRotated else { return }
            self.hasRotated = true
        }
        let ring = ModelEntity(mesh: .generatePlane(width: 0.012, depth: 0.012),
                                materials: [RingMaterialFactory.makeRingMaterial(color: reticleColor)])
        reticleService.start(in: arView, reticle: ring)

        zoomSyncSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            guard let self, let scale = self.placementCoordinator.contentEntity?.components[ZoomableComponent.self]?.scale else { return }
            let percent = Int((scale * 100).rounded())
            if percent != self.zoomPercent {
                self.zoomPercent = percent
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
                try await placementCoordinator
                    .place(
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
            placementCoordinator.remove(from: arView)
        }
        lockedTransform = nil
        explainStep = 0
        state = .aiming
        showsGestureTips = false
        reticleService.resume()
    }

    func enterExplain() {
        guard state == .surfaceLocked else { return }
        placementCoordinator.setZoom(5)
        explainStep = 1
        state = .explaining
        hasZoomed = false
        hasRotated = false
        showsGestureTips = true
        Task { @MainActor in
            _ = await placementCoordinator.showLightPath(reflectedColor: lockedRGB)
            await placementCoordinator.loadStepTimelines()
            pushExplainStep()
        }
    }

    func nextStep() {
        guard state == .explaining else { return }
        explainStep = min(explainStep + 1, ExplainStepLibrary.steps.count)
        pushExplainStep()
    }

    func prevStep() {
        guard state == .explaining else { return }
        explainStep = max(explainStep - 1, 1)
        pushExplainStep()
    }

    var currentExplainStep: ExplainStepContent {
        ExplainStepLibrary.steps[explainStep - 1]
    }

    private func pushExplainStep() {
        placementCoordinator.contentEntity?.components[ExplainStepComponent.self]?.currentStep = explainStep
        placementCoordinator.applyExplainStep(explainStep)
    }
}
