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

    func makeReticle() -> Entity {
        ReticleEntity.makeReticle()
    }

    func startIdleAnimation(on robot: Entity) {
        RobotEntity.loopIdleAnimation(on: robot)
    }
}
