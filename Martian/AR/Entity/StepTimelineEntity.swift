//
//  StepTimelineEntity.swift
//  Martian
//

import RealityKit
import HowITWorks
import Foundation

enum StepTimelineError: Error {
    case missingAnimation(String)
}

/// Loads the full "BayerFilterAnimation" Reality Composer Pro scene and plays the
/// Timelines authored inside it (Step1, Step2, Step3_Blue/Red/Green/White, Step4, Step5).
///
/// Unlike `LightRayAssetFactory`, which strips the scene down to a single template
/// entity (the light ray), this factory keeps the whole hierarchy intact so each
/// Timeline's `target` relationships (e.g. `Step2Components/Color_Sensor__Completed__1`,
/// `Step4Components/Bar_Blue`) resolve correctly when played.
enum StepTimelineFactory {
    private static let sceneName = "BayerFilterAnimation"
    private static let stepCount = 5

    /// Names of the top-level "Step{N}Components" groups authored in the scene
    /// (Step1Components ... Step5Components).
    static var stepComponentGroupNames: [String] {
        (1...stepCount).map { "Step\($0)Components" }
    }

    /// Loads a fresh copy of the authored scene, including every Step*Components group
    /// and every RealityKitTimeline defined in Reality Composer Pro.
    static func loadScene() async throws -> Entity {
        try await Entity(named: sceneName, in: howITWorksBundle)
    }

    /// A Timeline found in the scene, paired with the entity that actually owns the
    /// `AnimationLibraryComponent` holding it. The owner matters: a Timeline's action
    /// targets are resolved relative to the entity you play it on, so playing it on the
    /// wrong entity (e.g. an outer wrapper) silently does nothing.
    struct TimelineHandle {
        let host: Entity
        let resource: AnimationResource
        let key: String
    }

    /// Finds a Timeline by its authored name (e.g. "Step2").
    ///
    /// Two gotchas this works around, both confirmed by inspecting a loaded scene:
    /// 1. `Entity(named:)` hands back a *wrapper* entity; the compiled
    ///    `AnimationLibraryComponent` sits on a nested child, so `scene.availableAnimations`
    ///    on the outer entity returns an empty array. We walk the whole tree instead.
    /// 2. Every compiled resource's `name` is `"group"` — the useful identifier is the
    ///    library's dictionary *key*, a full prim path like `/Root/Step2`. So we match on
    ///    the key's last path component, not on `resource.name`.
    ///
    /// Reality Composer Pro also emits a `<name>__auto_generated_looping` twin for each
    /// Timeline; matching the basename exactly naturally selects the one-shot variant,
    /// and `looping: true` opts into the repeating one.
    static func findTimeline(named name: String, in root: Entity, looping: Bool = false) -> TimelineHandle? {
        let wantedBasename = looping ? "\(name)__auto_generated_looping" : name

        var found: TimelineHandle?
        func visit(_ entity: Entity) {
            if found != nil { return }
            if let library = entity.components[AnimationLibraryComponent.self] {
                for (key, resource) in library.animations {
                    let basename = key.split(separator: "/").last.map(String.init) ?? key
                    if basename == wantedBasename {
                        found = TimelineHandle(host: entity, resource: resource, key: key)
                        return
                    }
                }
            }
            for child in entity.children {
                visit(child)
                if found != nil { return }
            }
        }
        visit(root)
        return found
    }

    /// Plays a Timeline by its authored Reality Composer Pro name (e.g. "Step2", "Step4").
    ///
    /// Any Timeline already running on the same host is stopped first — otherwise the
    /// previous step's actions keep blending against the new one and transforms fight
    /// each other when you tap through steps quickly.
    @discardableResult
    static func playTimeline(
        named name: String,
        on scene: Entity,
        transitionDuration: TimeInterval = 0,
        looping: Bool = false
    ) throws -> AnimationPlaybackController {
        guard let handle = findTimeline(named: name, in: scene, looping: looping) else {
            throw StepTimelineError.missingAnimation(name)
        }
        handle.host.stopAllAnimations()
        return handle.host.playAnimation(handle.resource,
                                          transitionDuration: transitionDuration,
                                          startsPaused: false)
    }

    /// Stops every Timeline currently running anywhere in `root`.
    static func stopAllTimelines(in root: Entity) {
        root.stopAllAnimations()
        for child in root.children {
            stopAllTimelines(in: child)
        }
    }

    /// Shows only the "Step{step}Components" group inside `scene`, hiding every other
    /// Step*Components group. Pass a step with no matching group (e.g. 0) to hide all
    /// of them — used right after loading, before any step has been activated.
    static func showOnlyStepComponents(_ step: Int, in scene: Entity) {
        let activeName = "Step\(step)Components"
        for groupName in stepComponentGroupNames {
            guard let group = scene.findEntity(named: groupName) else { continue }
            group.isEnabled = (groupName == activeName)
        }
    }

    /// Names of animations RealityKit actually found on `scene`, for debugging when
    /// `playTimeline` can't find the Timeline you expect (e.g. it wasn't compiled in,
    /// or the name doesn't match what's authored in Reality Composer Pro).
    static func availableAnimationNames(in scene: Entity) -> [String] {
        scene.availableAnimations.map { $0.name ?? "<unnamed>" }
    }

    /// Walks the entire entity tree under `root` looking for `AnimationLibraryComponent`
    /// on any entity (not just `root` itself), and returns one line per animation found
    /// showing which entity actually holds it. Empty result means the Timelines truly
    /// weren't compiled into the loaded scene at all — not just a naming mismatch.
    static func debugFindAnimationLibraries(in root: Entity) -> [String] {
        var results: [String] = []
        func visit(_ entity: Entity, depth: Int) {
            if let library = entity.components[AnimationLibraryComponent.self] {
                for (key, resource) in library.animations {
                    results.append("[\(entity.name.isEmpty ? "<unnamed>" : entity.name)] key=\(key) name=\(resource.name ?? "nil")")
                }
            }
            for child in entity.children {
                visit(child, depth: depth + 1)
            }
        }
        visit(root, depth: 0)
        return results
    }

    /// Prints the entity name hierarchy under `root`, indented by depth, up to `maxDepth`.
    /// Useful for confirming whether `root` really is the "Root" prim from the USD file,
    /// or a synthetic wrapper entity around it.
    static func debugPrintHierarchy(_ root: Entity, maxDepth: Int = 3) {
        func visit(_ entity: Entity, depth: Int) {
            guard depth <= maxDepth else { return }
            let indent = String(repeating: "  ", count: depth)
            print("\(indent)- \(entity.name.isEmpty ? "<unnamed>" : entity.name) [\(type(of: entity))]")
            for child in entity.children {
                visit(child, depth: depth + 1)
            }
        }
        visit(root, depth: 0)
    }
}
