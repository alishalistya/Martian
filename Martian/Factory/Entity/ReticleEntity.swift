//
//  ReticleEntity.swift
//  Martian
//
//  Created by Shem Josh Lowell on 10/08/26.
//  Builds the placement marker. Geometry only — ReticleAppearanceSystem paints it.
//

import RealityKit

enum ReticleEntity {

    /// A ring, evenly spaced dashes and a centre dot, all untinted.
    static func make() -> Entity {
        let root = Entity()
        root.name = "PlacementReticle"

        let radius = ReticleConfig.diameter / 2

        root.addChild(makeRing(radius: radius))

        let angleStep = (2 * Float.pi) / Float(ReticleConfig.dashCount)
        for index in 0..<ReticleConfig.dashCount {
            root.addChild(makeDash(angle: angleStep * Float(index), radius: radius))
        }

        root.addChild(makeCenterDot())
        root.components.set(ReticleComponent(isPlacementAllowed: true))

        return root
    }

    private static func makeRing(radius: Float) -> ModelEntity {
        let mesh = makeRingMesh(
            outerRadius: radius,
            thickness: ReticleConfig.ringThickness,
            segments: ReticleConfig.ringSegments
        )
        let ring = ModelEntity(mesh: mesh, materials: [UnlitMaterial()])
        ring.name = ReticleComponent.Part.ring.rawValue
        return ring
    }

    private static func makeDash(angle: Float, radius: Float) -> ModelEntity {
        let mesh = MeshResource.generatePlane(
            width: ReticleConfig.dashLength,
            depth: ReticleConfig.dashThickness
        )
        let dash = ModelEntity(mesh: mesh, materials: [UnlitMaterial()])
        dash.name = ReticleComponent.Part.dash.rawValue
        dash.position = SIMD3<Float>(radius * cos(angle), 0.0005, radius * sin(angle))
        dash.orientation = simd_quatf(angle: angle + .pi / 2, axis: SIMD3<Float>(0, 1, 0))
        return dash
    }

    private static func makeCenterDot() -> ModelEntity {
        let mesh = MeshResource.generatePlane(
            width: ReticleConfig.centerDotDiameter,
            depth: ReticleConfig.centerDotDiameter,
            cornerRadius: ReticleConfig.centerDotDiameter / 2 // half-width ≈ a circle
        )
        let dot = ModelEntity(mesh: mesh, materials: [UnlitMaterial()])
        dot.name = ReticleComponent.Part.dot.rawValue
        dot.position = SIMD3<Float>(0, 0.001, 0)
        return dot
    }

    /// A flat annulus, falling back to a quad if the mesh cannot be generated.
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

        return (try? MeshResource.generate(from: [descriptor]))
            ?? MeshResource.generatePlane(width: outerRadius * 2, depth: outerRadius * 2)
    }
}
