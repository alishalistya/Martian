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
    private(set) var currentTransform: simd_float4x4?

    private var updateSubscription: Cancellable?
    private var reticleEntity: ModelEntity?
    private weak var arView: ARView?

    func start(in arView: ARView) {
        self.arView = arView
        let anchor = AnchorEntity(world: .zero)
        let ring = ModelEntity(mesh: .generatePlane(width: 0.012, depth: 0.012),
                                materials: [RingMaterialFactory.makeRingMaterial(color: .white)])
        ring.isEnabled = false
        anchor.addChild(ring)
        arView.scene.addAnchor(anchor)
        reticleEntity = ring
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
                                           allowing: .estimatedPlane,
                                           alignment: .any).first else {
            reticleEntity?.isEnabled = false
            currentTransform = nil
            return
        }
        reticleEntity?.isEnabled = true
        reticleEntity?.setTransformMatrix(result.worldTransform, relativeTo: nil)
        currentTransform = result.worldTransform
    }
}
