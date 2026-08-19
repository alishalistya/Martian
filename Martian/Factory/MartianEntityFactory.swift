//
//  MartianEntityFactory.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//  The app's entity factory: asset-backed, with placeholder fallbacks.
//

import Foundation
import RealityKit

struct MartianEntityFactory: EntityFactory {
    func makeRobot() async -> Entity {
        await RobotEntity.make()
    }

    func makeReticle() -> Entity {
        ReticleEntity.make()
    }

    func makeBoard() async -> Entity {
        await BoardEntity.make()
    }

    func makePart(_ kind: PartKind) async -> Entity {
        await PartEntity.make(kind)
    }

    func makeSensorAssembly() async -> Entity {
        await SensorAssemblyEntity.make()
    }

    func startIdleAnimation(on robot: Entity) {
        RobotEntity.loopIdleAnimation(on: robot)
    }

    func playSensorAttach(on robot: Entity) async -> TimeInterval {
        await RobotEntity.playSensorAttach(on: robot)
    }

    func floatSensorCore(in assembly: Entity) {
        SensorAssemblyEntity.floatSensorCore(in: assembly)
    }

    func settleSensorCore(in assembly: Entity) {
        SensorAssemblyEntity.settleSensorCore(in: assembly)
    }
}
