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

    /// The empty the board's own asset carries where the sensor is assembled.
    static let boardAssemblyAnchor = "ANCHOR_Assembly"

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

    /// The Bayer filter the four chips merge into, sitting on the photodiode.
    /// The group is kept whole rather than reduced to its mesh, because its
    /// authored place in the sensor is what puts it there.
    static let bayerFilterGroup = "Bayer_Filter"

    /// A stray light out of Blender inside the filter's asset, which has no
    /// business in the AR scene.
    static let bayerFilterLight = "Light"

    /// The die in the middle of the photodiode's package, which is what the
    /// filter covers — about half the package's width, not all of it.
    static let photodiodeDie = "TCS3200_Die"

    /// The timeline the filter pops up with, authored beside the scene.
    static let bayerFilterTimeline = "BayerFilter"

    /// Loads one named prim out of the shared scene, detached from it.
    static func loadPrim(_ prim: String) async -> Entity? {
        await loadPrims([prim])[prim]
    }

    /// Loads several prims in one pass, keeping each one's authored transform.
    /// The scene is the frame those transforms are written in, so prims taken
    /// out of it together still line up with one another.
    static func loadPrims(_ prims: [String]) async -> [String: Entity] {
        guard let scene = await loadScene() else { return [:] }
        return detach(prims, from: scene)
    }

    /// The whole scene, for the callers that need what is left of it as well as
    /// the prims they take out.
    static func loadScene() async -> Entity? {
        do {
            return try await Entity(named: name, in: martianContentBundle)
        } catch {
            print("MartianScene: failed to load \(name) — \(error.localizedDescription)")
            return nil
        }
    }

    /// Takes the named prims out of a loaded scene, keeping their transforms.
    static func detach(_ prims: [String], from scene: Entity) -> [String: Entity] {
        var detached: [String: Entity] = [:]

        for prim in prims {
            guard let entity = scene.findEntity(named: prim) else {
                print("MartianScene: \"\(prim)\" not found in \(name)")
                continue
            }
            entity.removeFromParent()
            detached[prim] = entity
        }
        return detached
    }
}
