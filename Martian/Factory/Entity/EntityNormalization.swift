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

    /// Scales the entity so its height in `root` matches `height`.
    func scaleToHeight(_ height: Float, in root: Entity) {
        let extent = visualBounds(relativeTo: root).extents.y
        guard extent > 0 else { return }
        scale *= height / extent
    }

    /// Scales the entity so its widest ground axis in `root` matches `width`.
    func scaleToWidth(_ width: Float, in root: Entity) {
        let extents = visualBounds(relativeTo: root).extents
        let widest = max(extents.x, extents.z)
        guard widest > 0 else { return }
        scale *= width / widest
    }

    /// Scales the entity so its longest axis in `root` matches `extent`.
    func scaleToLongestExtent(_ extent: Float, in root: Entity) {
        let extents = visualBounds(relativeTo: root).extents
        let longest = max(extents.x, max(extents.y, extents.z))
        guard longest > 0 else { return }
        scale *= extent / longest
    }

    /// Moves the pivot to the entity's centre in `root`.
    func centerPivot(in root: Entity) {
        position -= visualBounds(relativeTo: root).center
    }

    /// Drops the pivot so the entity rests on y = 0 of `root`.
    func seatOnGround(in root: Entity) {
        let bounds = visualBounds(relativeTo: root)
        guard bounds.extents.y > 0 else { return }
        position.y -= bounds.min.y
    }
}
