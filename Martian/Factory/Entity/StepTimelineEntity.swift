//
//  StepTimelineEntity.swift
//  Martian
//

import RealityKit
import MartianContent
import Foundation

enum StepTimelineError: Error {
    case missingAnimation(String)
}

enum StepTimelineFactory {
    private static let sceneName = MartianScene.bayerFilterAnimation
    private static let stepCount = 5

    static var stepComponentGroupNames: [String] {
        (1...stepCount).map { "Step\($0)Components" }
    }

    static func loadScene() async throws -> Entity {
        try await Entity(named: sceneName, in: martianContentBundle)
    }

    struct TimelineHandle {
        let host: Entity
        let resource: AnimationResource
        let key: String
    }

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

    @discardableResult
    static func playTimeline(
        named name: String,
        on scene: Entity,
        transitionDuration: TimeInterval = 0,
        looping: Bool = false
    ) throws -> AnimationPlaybackController {
        let handle = findTimeline(named: name, in: scene, looping: looping)
            ?? (looping ? findTimeline(named: name, in: scene, looping: false) : nil)

        guard let handle else {
            throw StepTimelineError.missingAnimation(name)
        }
        handle.host.stopAllAnimations()
        return handle.host.playAnimation(handle.resource,
                                          transitionDuration: transitionDuration,
                                          startsPaused: false)
    }

    static func stopAllTimelines(in root: Entity) {
        root.stopAllAnimations()
        for child in root.children {
            stopAllTimelines(in: child)
        }
    }

    struct SceneBaseline {
        fileprivate let transforms: [Entity.ID: Transform]
        fileprivate let enabled: [Entity.ID: Bool]
    }

    static func captureBaseline(of root: Entity) -> SceneBaseline {
        var transforms: [Entity.ID: Transform] = [:]
        var enabled: [Entity.ID: Bool] = [:]

        func visit(_ entity: Entity) {
            transforms[entity.id] = entity.transform
            enabled[entity.id] = entity.isEnabled
            for child in entity.children {
                visit(child)
            }
        }
        visit(root)

        return SceneBaseline(transforms: transforms, enabled: enabled)
    }

    static func restoreBaseline(_ baseline: SceneBaseline, in root: Entity) {
        func visit(_ entity: Entity) {
            if let transform = baseline.transforms[entity.id] {
                entity.transform = transform
            }
            if let isEnabled = baseline.enabled[entity.id] {
                entity.isEnabled = isEnabled
            }
            for child in entity.children {
                visit(child)
            }
        }
        visit(root)
    }

    static var hiddenEntitiesByStep: [Int: [String]] = [
        2: ["PlaneObject_Temp_"]
    ]

    static func applyHiddenEntities(forStep step: Int, in scene: Entity) {
        guard let names = hiddenEntitiesByStep[step], !names.isEmpty,
              let group = scene.findEntity(named: "Step\(step)Components") else { return }

        let wanted = Set(names)
        func visit(_ entity: Entity) {
            if wanted.contains(entity.name) {
                entity.isEnabled = false
                return
            }
            for child in entity.children { visit(child) }
        }
        visit(group)
    }

    static func showOnlyStepComponents(_ step: Int, in scene: Entity) {
        let activeName = "Step\(step)Components"
        for groupName in stepComponentGroupNames {
            guard let group = scene.findEntity(named: groupName) else { continue }
            group.isEnabled = (groupName == activeName)
        }
    }

    static var stepsHidingScene: Set<Int> = [1, 5]

    static func applySceneVisibility(forStep step: Int, in scene: Entity) {
        scene.isEnabled = !stepsHidingScene.contains(step)
    }

    static func availableAnimationNames(in scene: Entity) -> [String] {
        scene.availableAnimations.map { $0.name ?? "<unnamed>" }
    }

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
