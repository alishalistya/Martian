//
//  RGBWaveEntity.swift
//  Martian
//

import RealityKit

enum RGBWaveFactory {
    static var step3GroupName = "Step3Components"
    static var groupName = "RGBWave"
    static var waveNames = ["BlueWave", "GreenWave", "RedWave", "WhiteWave"]

    static var alignToSensorAxis = true

    static var centerOffset = SIMD3<Float>(0, -0.015, 0)

    static var forceSquare = true

    static var squareSide: Float?

    static var spreadScale: Float = 0.3

    static var waveScale: Float = 0.7

    static var perWaveOffset: [String: SIMD3<Float>] = [:]

    static var logPlacement = true

    private struct Authored {
        let positions: [String: SIMD3<Float>]
        let scales: [String: SIMD3<Float>]
        let centroid: SIMD3<Float>
        let squareHalf: Float
    }

    private static var authored: Authored?

    static func clearAuthored() {
        authored = nil
    }

    static func apply(in scene: Entity) {
        guard let step3 = findDescendant(named: step3GroupName, in: scene),
              let group = findDescendant(named: groupName, in: step3) else { return }

        let waves = waveNames.compactMap { name in
            findDescendant(named: name, in: group).map { (name: name, entity: $0) }
        }
        guard !waves.isEmpty else {
            if logPlacement { print("RGBWave: no waves found under \(groupName)") }
            return
        }

        let state = authored ?? capture(waves, in: step3)
        authored = state

        var centre = state.centroid
        if alignToSensorAxis {
            centre.x = 0
            centre.z = 0
        }
        centre += centerOffset

        let half = ((squareSide.map { $0 / 2 } ?? state.squareHalf)) * spreadScale

        for wave in waves {
            guard let basePosition = state.positions[wave.name],
                  let baseScale = state.scales[wave.name] else { continue }

            var spread = (basePosition - state.centroid) * spreadScale
            if forceSquare {
                spread.x = spread.x < 0 ? -half : half
                spread.z = spread.z < 0 ? -half : half
            }

            let extra = perWaveOffset[wave.name] ?? .zero

            wave.entity.setPosition(centre + spread + extra, relativeTo: step3)
            wave.entity.transform.scale = baseScale * waveScale
        }

        if logPlacement {
            print("""
            RGBWave placement:
              authored centre \(state.centroid)
              applied centre  \(centre)
              square \(forceSquare), side \(half * 2)
              spread \(spreadScale), wave \(waveScale)
            """)
        }
    }

    private static func capture(_ waves: [(name: String, entity: Entity)], in step3: Entity) -> Authored {
        var positions: [String: SIMD3<Float>] = [:]
        var scales: [String: SIMD3<Float>] = [:]
        var sum = SIMD3<Float>.zero

        for wave in waves {
            let position = wave.entity.position(relativeTo: step3)
            positions[wave.name] = position
            scales[wave.name] = wave.entity.transform.scale
            sum += position
        }

        let centroid = sum / Float(waves.count)
        let halfX = positions.values.map { abs($0.x - centroid.x) }.max() ?? 0
        let halfZ = positions.values.map { abs($0.z - centroid.z) }.max() ?? 0

        return Authored(positions: positions,
                         scales: scales,
                         centroid: centroid,
                         squareHalf: (halfX + halfZ) / 2)
    }

    private static func findDescendant(named name: String, in root: Entity) -> Entity? {
        if root.name == name { return root }
        for child in root.children {
            if let match = findDescendant(named: name, in: child) { return match }
        }
        return nil
    }
}
