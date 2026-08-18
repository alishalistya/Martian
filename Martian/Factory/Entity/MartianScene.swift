//
//  MartianScene.swift
//  Martian
//
//  The one place the shared Reality Composer Pro scene and its prims are named.
//

import Foundation
import MartianContent
import RealityKit

enum MartianScene {
    static let name = "Robot"
    static let robot = "robot_shem"
    static let board = "Workspace_table"

    /// The How It Works explainer's own scene, authored as five step groups.
    static let bayerFilterAnimation = "BayerFilterAnimation"

    static let ledLights = "Led_Lights"
    static let headerPin1 = "HeaderPin1"
    static let headerPin2 = "HeaderPin2"
    static let rangkaColor = "RangkaColor"
    static let photodiode = "Photodiode"
    static let filterChipRed = "FilterChip_Red"
    static let filterChipGreen = "FilterChip_Green"
    static let filterChipBlue = "FilterChip_Blue"
    static let filterChipClear = "FilterChip_Clear"

    /// Loads one named prim out of the shared scene, detached from it.
    static func loadPrim(_ prim: String) async -> Entity? {
        do {
            let scene = try await Entity(named: name, in: martianContentBundle)
            guard let entity = scene.findEntity(named: prim) else {
                print("MartianScene: \"\(prim)\" not found in \(name)")
                return nil
            }
            entity.removeFromParent()
            return entity
        } catch {
            print("MartianScene: failed to load \(name) — \(error.localizedDescription)")
            return nil
        }
    }
}
