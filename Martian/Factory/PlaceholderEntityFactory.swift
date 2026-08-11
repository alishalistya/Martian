//
//  PlaceholderEntityFactory.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//

import RealityKit
 
struct PlaceholderEntityFactory: EntityFactory {
    func makeRobot() async -> Entity {
        await RobotEntity.makeFromAsset()
    }
 
//    func makeAssemblyOverlayBox() -> Entity {
//        AssemblyOverlayBoxEntity.makePlaceholder()
//    }
    
    func makeReticle() -> Entity {
        ReticleEntity.makeReticle()
    }
    
    func updateReticleAppearance(_ reticle: Entity, isPlacementAllowed: Bool) {
        ReticleEntity.updateAppearance(of: reticle, isPlacementAllowed: isPlacementAllowed)
    }
}
