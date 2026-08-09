//
//  ARSceneViewModel.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//


import ARKit
import Combine
import RealityKit

final class ARSceneViewModel: ObservableObject {
    @Published var isFloorDetected = false
    @Published var isRobotSpawned = false

    private var floorTransform: simd_float4x4?
    private let spawnService = RobotSpawnService()
    private let model = RobotModel()
    private let reticleService = SurfaceReticleService(raycastTarget: .existingPlaneGeometry,
                                                         raycastAlignment: .horizontal)

    weak var arView: ARView?

    func onFloorDetected(transform: simd_float4x4) {
        guard floorTransform == nil else { return }
        floorTransform = transform
        isFloorDetected = true
    }

    func attach(arView: ARView) {
        self.arView = arView
        let reticle = ReticleEntityFactory.make(width: model.width, depth: model.depth)
        reticleService.start(in: arView, reticle: reticle)
    }

    func spawnRobot() {
        guard let arView = arView,
              let transform = reticleService.currentTransform,
              !isRobotSpawned else { return }
        Task {
            do {
                try await spawnService
                    .spawn(model: model, at: transform, in: arView)
                isRobotSpawned = true
                reticleService.pause()
            } catch {
                print(error)
            }
        }
    }
}