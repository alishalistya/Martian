//
//  ReticleTrackingService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit
import Combine

final class ReticleTrackingService {
    private(set) var currentTransform: simd_float4x4?

    private var updateSubscription: Cancellable?
    private let reticleAnchor = AnchorEntity(world: .zero)
    private var reticleEntity: ModelEntity?

    func start(in arView: ARView, footprint: (width: Float, depth: Float)) {
        let reticle = ReticleEntityFactory.make(width: footprint.width, depth: footprint.depth)
        reticleAnchor.addChild(reticle)
        reticleEntity = reticle
        arView.scene.addAnchor(reticleAnchor)

        updateSubscription = arView.scene.subscribe(to: SceneEvents.Update.self) { [weak self] _ in
            self?.raycastAndUpdate(in: arView)
        }
    }

    private func raycastAndUpdate(in arView: ARView) {
        let screenCenter = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        guard let result = arView.raycast(from: screenCenter,
                                           allowing: .existingPlaneGeometry,
                                           alignment: .horizontal).first else {
            reticleEntity?.isEnabled = false
            currentTransform = nil
            return
        }
        reticleAnchor.transform = Transform(matrix: result.worldTransform)
        reticleEntity?.isEnabled = true
        currentTransform = result.worldTransform
    }

    func stop() {
        updateSubscription?.cancel()
        reticleEntity?.isEnabled = false
    }
}
