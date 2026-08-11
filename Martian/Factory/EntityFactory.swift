//
//  EntityFactory.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//

import RealityKit

protocol EntityFactory {
    func makeRobot() async -> Entity
//    func makeAssemblyOverlayBox() -> Entity
    func makeReticle() -> Entity
    func updateReticleAppearance(_ reticle: Entity, isPlacementAllowed: Bool)
}
