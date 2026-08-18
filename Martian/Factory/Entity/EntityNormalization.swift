//
//  EntityNormalization.swift
//  Martian
//
//  Sizing and seating helpers shared by the asset-backed entity builders.
//
//  Always measured in the wrapping root's space: the prims carry baked
//  rotations and scales, so their own space reads the wrong axes.
//

import RealityKit

extension Entity {

    func scaleToHeight(_ height: Float, in root: Entity) {
        let extent = visualBounds(relativeTo: root).extents.y
        guard extent > 0 else { return }
        scale *= height / extent
    }

    func scaleToWidth(_ width: Float, in root: Entity) {
        let extents = visualBounds(relativeTo: root).extents
        let widest = max(extents.x, extents.z)
        guard widest > 0 else { return }
        scale *= width / widest
    }

    func scaleToLongestExtent(_ extent: Float, in root: Entity) {
        let extents = visualBounds(relativeTo: root).extents
        let longest = max(extents.x, max(extents.y, extents.z))
        guard longest > 0 else { return }
        scale *= extent / longest
    }

    func centerPivot(in root: Entity) {
        position -= visualBounds(relativeTo: root).center
    }

    func seatOnGround(in root: Entity) {
        let bounds = visualBounds(relativeTo: root)
        guard bounds.extents.y > 0 else { return }
        position.y -= bounds.min.y
    }
}
