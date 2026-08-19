//
//  EntityFactory.swift
//  Martian
//
//  Created by Shem Josh Lowell on 07/08/26.
//  Creation of the mission's entities, already tagged with their components.
//

import Foundation
import RealityKit

protocol EntityFactory {
    func makeRobot() async -> Entity
    func makeReticle() -> Entity
    func makeBoard() async -> Entity
    func makePart(_ kind: PartKind) async -> Entity
    func makeSensorAssembly() async -> Entity

    func startIdleAnimation(on robot: Entity)
    func playSensorAttach(on robot: Entity) async -> TimeInterval
    func floatSensorCore(in assembly: Entity)
    func settleSensorCore(in assembly: Entity)
}
