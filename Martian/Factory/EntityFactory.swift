//
//  EntityFactory.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//

import RealityKit

protocol EntityFactory {
    func makeRobot() async -> Entity
    func makeReticle() -> Entity

    func startIdleAnimation(on robot: Entity)
}
