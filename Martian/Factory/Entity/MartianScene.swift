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

    /// The robot's assemble clip, bound onto `robot_shem`'s animation library.
    /// It drives the robot alone, so it is only the fallback now.
    static let robotAssembleAnimation = "robot-animation-assemble"

    /// The authored assemble prim: the robot and the color sensor together,
    /// which is what the ending needs, and the clip its library carries.
    static let robotAssemble = "robot_assemble"
    static let robotAssembleSubtree = "default subtree animation"

    /// The rig inside that prim, which the robot's own normalisation is
    /// measured against — the sensor starts well above it and would otherwise
    /// be measured with it.
    static let robotAssembleRig = "Robot_Rig"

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
    ///
    /// They are cloned out of a template loaded once, rather than out of a
    /// scene read again per call — that was eleven full loads of the asset
    /// across one mission. The template is never handed out or mutated, so each
    /// caller sees exactly the intact scene a fresh load would have given it,
    /// and a clone keeps the same local transform `removeFromParent()` leaves
    /// behind. Clones share the underlying meshes and materials.
    static func loadPrims(_ prims: [String]) async -> [String: Entity] {
        guard let template = await template() else { return [:] }

        var loaded: [String: Entity] = [:]
        for prim in prims {
            guard let entity = template.findEntity(named: prim) else {
                print("MartianScene: \"\(prim)\" not found in \(name)")
                continue
            }
            loaded[prim] = entity.clone(recursive: true)
        }
        return loaded
    }

    /// The scene kept for cloning. Held as the task rather than the result, so
    /// callers arriving together share one load instead of racing into several.
    private static var loading: Task<Entity?, Never>?

    private static func template() async -> Entity? {
        if let loading { return await loading.value }

        let task = Task { await loadScene() }
        loading = task
        return await task.value
    }

    /// The whole scene, freshly loaded, for the callers that need what is left
    /// of it as well as the prims they take out — and that prune it, which is
    /// why they cannot be handed the shared template.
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
