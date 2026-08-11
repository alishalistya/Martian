//
//  SurfaceReticleService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import Combine
import RealityKit

final class SurfaceReticleService {
    var currentTransform: simd_float4x4? {
        reticleEntity?.components[SurfaceTrackingComponent.self]?.currentTransform
    }

    private let raycastTarget: ARRaycastQuery.Target
    private let raycastAlignment: ARRaycastQuery.TargetAlignment

    private var updateSubscription: Cancellable?
    private var reticleEntity: ModelEntity?
    private weak var arView: ARView?

    init(raycastTarget: ARRaycastQuery.Target = .existingPlaneGeometry,
         raycastAlignment: ARRaycastQuery.TargetAlignment = .horizontal) {
        self.raycastTarget = raycastTarget
        self.raycastAlignment = raycastAlignment
    }

    func start(in arView: ARView, reticle: ModelEntity) {
        self.arView = arView
        reticle.components.set(SurfaceTrackingComponent(raycastTarget: raycastTarget,
                                                          raycastAlignment: raycastAlignment))
        let anchor = AnchorEntity(world: .zero)
        reticle.isEnabled = false
        anchor.addChild(reticle)
        arView.scene.addAnchor(anchor)
        reticleEntity = reticle
        resume()
    }

    func resume() {
        guard let arView = arView else { return }
        reticleEntity?.components[SurfaceTrackingComponent.self]?.isTracking = true
        updateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.raycastAndUpdate()
        }
    }

    func pause() {
        updateSubscription?.cancel()
        updateSubscription = nil
        reticleEntity?.components[SurfaceTrackingComponent.self]?.isTracking = false
        reticleEntity?.components[SurfaceTrackingComponent.self]?.currentTransform = nil
    }

    private func raycastAndUpdate() {
        guard let arView = arView else { return }
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        let result = arView.raycast(from: center,
                                     allowing: raycastTarget,
                                     alignment: raycastAlignment).first
        reticleEntity?.components[SurfaceTrackingComponent.self]?.currentTransform = result?.worldTransform
    }
}
