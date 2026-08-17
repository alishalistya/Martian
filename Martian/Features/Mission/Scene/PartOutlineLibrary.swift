//
//  PartOutlineLibrary.swift
//  Martian
//
//  The traced outline of each part, published to the overlays that draw it.
//

import CoreGraphics
import Observation
import RealityKit

@MainActor
@Observable
final class PartOutlineLibrary {

    private var contours: [PartKind: [[CGPoint]]] = [:]

    // Empty until the part has been traced; the overlay falls back to a plain frame.
    subscript(kind: PartKind) -> [[CGPoint]] {
        contours[kind] ?? []
    }

    /// Traces the entity's geometry off the main actor and keeps the result.
    func capture(_ kind: PartKind, from entity: Entity) async {
        guard contours[kind] == nil else { return }

        let triangles = MeshSilhouette.triangles(of: entity)
        guard !triangles.isEmpty else { return }

        contours[kind] = await Task.detached { MeshSilhouette.contours(from: triangles) }.value
    }

    func removeAll() {
        contours = [:]
    }
}
