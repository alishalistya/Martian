//
//  SurfaceReticleService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import Combine
import RealityKit

/// Reticle service yang dipakai bareng sama fitur yang butuh nge-track
/// permukaan secara live (raycast tiap frame) dan nunjukin preview visual
/// di titik itu. Bentuk reticle-nya di-inject dari luar lewat
/// `start(in:reticle:)`, jadi tiap fitur bebas pake visual sendiri
/// (footprint plane, ring, dll) tanpa duplikasi logic tracking-nya.
final class SurfaceReticleService {
    private(set) var currentTransform: simd_float4x4?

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
        let anchor = AnchorEntity(world: .zero)
        reticle.isEnabled = false
        anchor.addChild(reticle)
        arView.scene.addAnchor(anchor)
        reticleEntity = reticle
        resume()
    }

    func resume() {
        guard let arView = arView else { return }
        updateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.raycastAndUpdate()
        }
    }

    func pause() {
        updateSubscription?.cancel()
        updateSubscription = nil
        reticleEntity?.isEnabled = false
        currentTransform = nil
    }

    private func raycastAndUpdate() {
        guard let arView = arView else { return }
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        guard let result = arView.raycast(from: center,
                                           allowing: raycastTarget,
                                           alignment: raycastAlignment).first else {
            reticleEntity?.isEnabled = false
            currentTransform = nil
            return
        }
        reticleEntity?.isEnabled = true
        reticleEntity?.setTransformMatrix(result.worldTransform, relativeTo: nil)
        currentTransform = result.worldTransform
    }
}
