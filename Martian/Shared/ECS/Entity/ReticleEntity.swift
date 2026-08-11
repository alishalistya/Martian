//
//  ReticleEntity.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//

import RealityKit
import UIKit

enum ReticleEntity {

    private static let ringEntityName = "ReticleRing"
    private static let dashEntityName = "ReticleDash"
    private static let dotEntityName = "ReticleDot"

    static func makeReticle() -> Entity {
        let root = Entity()
        root.name = "PlacementReticle"

        let radius = CalibrationConfig.reticleDiameter / 2

        root.addChild(makeRing(radius: radius))

        let angleStep = (2 * Float.pi) / Float(CalibrationConfig.reticleDashCount)
        for index in 0..<CalibrationConfig.reticleDashCount {
            root.addChild(makeDash(angle: angleStep * Float(index), radius: radius))
        }

        root.addChild(makeCenterDot())

        updateAppearance(of: root, isPlacementAllowed: true)

        // The tag that lets ReticleRaycastSystem/ReticleAppearanceSystem find it.
        root.components.set(ReticleComponent(isPlacementAllowed: true, appliedPlacementAllowed: true))

        return root
    }

    static func updateAppearance(of reticle: Entity, isPlacementAllowed: Bool) {
        for child in reticle.children {
            guard let model = child as? ModelEntity else { continue }

            var material = UnlitMaterial()
            switch child.name {
            case dotEntityName:
                material.color = .init(tint: dotColor(isPlacementAllowed: isPlacementAllowed))
            case dashEntityName:
                material.color = .init(tint: dashColor(isPlacementAllowed: isPlacementAllowed))
            default: // ringEntityName
                material.color = .init(tint: ringColor(isPlacementAllowed: isPlacementAllowed))
            }
            model.model?.materials = [material]
        }
    }

    private static func makeRing(radius: Float) -> ModelEntity {
        let mesh = makeRingMesh(
            outerRadius: radius,
            thickness: CalibrationConfig.reticleRingThickness,
            segments: CalibrationConfig.reticleRingSegments
        )
        var material = UnlitMaterial()
        material.color = .init(tint: ringColor(isPlacementAllowed: true))

        let ring = ModelEntity(mesh: mesh, materials: [material])
        ring.name = ringEntityName
        return ring
    }

    private static func makeDash(angle: Float, radius: Float) -> ModelEntity {
        let mesh = MeshResource.generatePlane(
            width: CalibrationConfig.reticleDashLength,
            depth: CalibrationConfig.reticleDashThickness
        )
        var material = UnlitMaterial()
        material.color = .init(tint: dashColor(isPlacementAllowed: true))

        let dash = ModelEntity(mesh: mesh, materials: [material])
        dash.name = dashEntityName
        dash.position = SIMD3<Float>(radius * cos(angle), 0.0005, radius * sin(angle))
        dash.orientation = simd_quatf(angle: angle + .pi / 2, axis: SIMD3<Float>(0, 1, 0))
        return dash
    }

    private static func makeCenterDot() -> ModelEntity {
        let mesh = MeshResource.generatePlane(
            width: CalibrationConfig.reticleCenterDotDiameter,
            depth: CalibrationConfig.reticleCenterDotDiameter,
            cornerRadius: CalibrationConfig.reticleCenterDotDiameter / 2 // half-width ≈ a circle
        )
        var material = UnlitMaterial()
        material.color = .init(tint: dotColor(isPlacementAllowed: true))

        let dot = ModelEntity(mesh: mesh, materials: [material])
        dot.name = dotEntityName
        dot.position = SIMD3<Float>(0, 0.001, 0)
        return dot
    }

    private static func makeRingMesh(outerRadius: Float, thickness: Float, segments: Int) -> MeshResource {
        let innerRadius = max(outerRadius - thickness, 0.001)

        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        positions.reserveCapacity((segments + 1) * 2)
        normals.reserveCapacity((segments + 1) * 2)

        for i in 0...segments {
            let angle = (Float(i) / Float(segments)) * 2 * Float.pi
            let cosA = cos(angle)
            let sinA = sin(angle)
            positions.append(SIMD3<Float>(outerRadius * cosA, 0, outerRadius * sinA))
            positions.append(SIMD3<Float>(innerRadius * cosA, 0, innerRadius * sinA))
            normals.append(SIMD3<Float>(0, 1, 0))
            normals.append(SIMD3<Float>(0, 1, 0))
        }

        var indices: [UInt32] = []
        indices.reserveCapacity(segments * 6)
        for i in 0..<segments {
            let outerA = UInt32(i * 2)
            let innerA = UInt32(i * 2 + 1)
            let outerB = UInt32((i + 1) * 2)
            let innerB = UInt32((i + 1) * 2 + 1)
            indices.append(contentsOf: [outerA, innerA, outerB])
            indices.append(contentsOf: [innerA, innerB, outerB])
        }

        var descriptor = MeshDescriptor(name: "ReticleRingMesh")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(indices)

        if let mesh = try? MeshResource.generate(from: [descriptor]) {
            return mesh
        }
        return MeshResource.generatePlane(width: outerRadius * 2, depth: outerRadius * 2)
    }

    private static func ringColor(isPlacementAllowed: Bool) -> UIColor {
        isPlacementAllowed
            ? UIColor.white.withAlphaComponent(0.7)
            : UIColor.systemRed.withAlphaComponent(0.75)
    }

    private static func dashColor(isPlacementAllowed: Bool) -> UIColor {
        isPlacementAllowed
            ? UIColor.white.withAlphaComponent(0.95)
            : UIColor.systemRed.withAlphaComponent(0.95)
    }

    private static func dotColor(isPlacementAllowed: Bool) -> UIColor {
        isPlacementAllowed
            ? UIColor.white.withAlphaComponent(0.9)
            : UIColor.systemRed.withAlphaComponent(0.9)
    }
}
