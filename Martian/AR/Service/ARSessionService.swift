//
//  ARSessionService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import ARKit
import RealityKit

final class ARSessionService {
    func start(on arView: ARView,
               planeDetection: ARWorldTrackingConfiguration.PlaneDetection = [.horizontal]) {
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = planeDetection
        arView.session.run(config)
    }
}
