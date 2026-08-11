//
//  SurfaceTrackingComponent.swift
//  Martian
//

import ARKit
import RealityKit

struct SurfaceTrackingComponent: RealityKit.Component {
    var raycastTarget: ARRaycastQuery.Target
    var raycastAlignment: ARRaycastQuery.TargetAlignment
    var isTracking: Bool = true
    var currentTransform: simd_float4x4?
}
