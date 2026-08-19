//
//  LightRayAssetEntity.swift
//  Martian
//

import RealityKit
import MartianContent
import UIKit

enum LightRayAssetError: Error {
    case missingLightRay
}

/// Loads the authored light ray from step 1 and drives its shine loop.
enum LightRayAssetFactory {
    private static let targetDiameter: Float = 0.005
    private static let lightColor: UIColor = .white
    private static let lightIntensityScale: Float = 0.001

    private static let sceneName = MartianScene.bayerFilterAnimation
    private static let step1ComponentsName = "Step1Components"
    private static let lightRayName = "LightRay"

    /// Clones the authored ray `count` times, each hanging from its own top edge.
    static func makeIncidentRays(count: Int, rayHeight: Float) async -> [Entity] {
        guard count > 0 else { return [] }
        do {
            let scene = try await Entity(named: sceneName, in: martianContentBundle)
            
            for child in scene.children where child.name != step1ComponentsName {
                child.isEnabled = false
            }

            guard let template = scene.findEntity(named: lightRayName) else {
                throw LightRayAssetError.missingLightRay
            }

            let rawBounds = template.visualBounds(relativeTo: nil)
            template.removeFromParent()

            let rawHeight = max(rawBounds.extents.y, 0.0001)
            let rawDiameter = max(max(rawBounds.extents.x, rawBounds.extents.z), 0.0001)
            template.scale = SIMD3(targetDiameter / rawDiameter,
                                    rayHeight / rawHeight,
                                    targetDiameter / rawDiameter)

            if var spot = template.components[SpotLightComponent.self] {
                spot.color = lightColor
                spot.intensity *= lightIntensityScale
                template.components[SpotLightComponent.self] = spot
            }

            return (0..<count).map { _ in topAnchoredContainer(wrapping: template.clone(recursive: true)) }
        } catch {
            print("LightRayAssetFactory: falling back to procedural rays - \(error)")
            return (0..<count).map { _ in
                let box = ModelEntity(mesh: .generateBox(size: [0.0015, rayHeight, 0.0015]),
                                       materials: [UnlitMaterial(color: .yellow)])
                return topAnchoredContainer(wrapping: box)
            }
        }
    }

    private static func topAnchoredContainer(wrapping entity: Entity) -> Entity {
        let container = Entity()
        container.addChild(entity)

        let bounds = entity.visualBounds(relativeTo: container)
        let topOffset = SIMD3<Float>(bounds.center.x,
                                      bounds.center.y + bounds.extents.y / 2,
                                      bounds.center.z)
        entity.position -= topOffset

        return container
    }

    private static var loopFullScaleY: [Entity.ID: Float] = [:]

    private static var loopGeneration: [Entity.ID: Int] = [:]

    /// Grows the ray down from its top edge, over and over, so light reads as arriving.
    static func playShineInLoop(_ rayContainer: Entity, duration: TimeInterval = 3.0, delay: TimeInterval = 0) {
        let fullScaleY = loopFullScaleY[rayContainer.id] ?? rayContainer.transform.scale.y
        loopFullScaleY[rayContainer.id] = fullScaleY

        let generation = (loopGeneration[rayContainer.id] ?? 0) + 1
        loopGeneration[rayContainer.id] = generation

        rayContainer.stopAllAnimations()

        var shrunk = rayContainer.transform
        shrunk.scale.y = max(fullScaleY * 0.02, 0.0001)
        rayContainer.transform = shrunk

        var grown = shrunk
        grown.scale.y = fullScaleY

        let growAnimation = FromToByAnimation(from: shrunk, to: grown, duration: duration,
                                               timing: .easeOut, bindTarget: .transform)

        let start = { [weak rayContainer] in
            guard let rayContainer else { return }
            guard loopGeneration[rayContainer.id] == generation else { return }
            guard let resource = try? AnimationResource.generate(with: growAnimation) else { return }
            rayContainer.playAnimation(resource.repeat(duration: .infinity))
        }

        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: start)
        } else {
            start()
        }
    }

    static func stopShineLoop(_ rayContainer: Entity) {
        loopGeneration[rayContainer.id] = (loopGeneration[rayContainer.id] ?? 0) + 1
        rayContainer.stopAllAnimations()

        if let fullScaleY = loopFullScaleY[rayContainer.id] {
            var restored = rayContainer.transform
            restored.scale.y = fullScaleY
            rayContainer.transform = restored
        }
    }

    static func forgetShineLoop(_ rayContainer: Entity) {
        loopFullScaleY.removeValue(forKey: rayContainer.id)
        loopGeneration.removeValue(forKey: rayContainer.id)
    }
}
