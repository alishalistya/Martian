//
//  PartCaptureSystem.swift
//  Martian
//
//  Measures the tapped part against the on-screen silhouette and fills the
//  capture dwell while the two roughly match.
//

import ARKit
import RealityKit

struct PartCaptureSystem: System {

    init(scene: Scene) {}

    func update(context: SceneUpdateContext) {
        guard let anchor = context.scene.entities(with: PartCaptureComponent.self).first,
              let capture = anchor.components[PartCaptureComponent.self]
        else { return }

        guard let target = capture.target, let arView = capture.arView else {
            publish(.unavailable, progress: 0, on: anchor, readings: capture.readings)
            return
        }

        var reading = Self.match(target, in: arView)
        let progress = Self.advance(
            capture.progress,
            isAligned: reading.isAligned,
            deltaTime: Float(context.deltaTime)
        )
        reading.progress = progress

        publish(reading, progress: progress, on: anchor, readings: capture.readings)
    }

    private func publish(
        _ reading: PartCaptureReading,
        progress: Float,
        on anchor: Entity,
        readings: ARSceneReadings
    ) {
        if readings.partCapture != reading {
            readings.partCapture = reading
        }
        guard anchor.components[PartCaptureComponent.self]?.progress != progress else { return }
        anchor.updateComponent(PartCaptureComponent.self) { $0.progress = progress }
    }

    // Where the part sits on screen, how much of the frame it fills, and how near it is.
    private static func match(_ part: Entity, in arView: ARView) -> PartCaptureReading {
        var reading = PartCaptureReading()
        reading.isTracking = true

        let camera = arView.cameraTransform
        // The glow is a child of the part and dwarfs it, so the match is taken
        // from the geometry alone.
        let measured = part.descendant(named: PartComponent.Part.content.rawValue) ?? part
        let bounds = measured.visualBounds(relativeTo: nil)

        reading.isCloseEnough = simd_distance(camera.translation, bounds.center) <= PartConfig.captureDistance

        guard camera.hasInFront(bounds.center),
              let screenBounds = projectedBounds(of: bounds, in: arView),
              arView.bounds.intersects(screenBounds)
        else { return reading }

        // Measured against the same frame the overlay draws, so both follow the device.
        let viewport = arView.bounds.size
        let center = CGPoint(x: screenBounds.midX, y: screenBounds.midY)
        reading.isOnScreen = true
        reading.centerOffset = hypot(center.x - arView.bounds.midX, center.y - arView.bounds.midY)
        reading.fillRatio = max(screenBounds.width, screenBounds.height)
            / PartConfig.captureFrameSize(in: viewport)
        reading.isAligned = reading.isCloseEnough
            && reading.centerOffset <= PartConfig.captureCenterTolerance(in: viewport)
            && PartConfig.captureFillRange.contains(reading.fillRatio)
        reading.guidance = guidance(for: reading)

        return reading
    }

    // Read off the same numbers the alignment test uses, so the hint can never
    // contradict the frame: silent once matched, or while there is nothing to measure.
    private static func guidance(for reading: PartCaptureReading) -> CaptureGuidance? {
        guard reading.isOnScreen, !reading.isAligned else { return nil }

        if !reading.isCloseEnough || reading.fillRatio < PartConfig.captureFillRange.lowerBound {
            return .moveCloser
        }
        if reading.fillRatio > PartConfig.captureFillRange.upperBound {
            return .moveBack
        }
        return nil
    }

    // The screen-space box the part's world bounds project into.
    private static func projectedBounds(of bounds: BoundingBox, in arView: ARView) -> CGRect? {
        var points: [CGPoint] = []
        points.reserveCapacity(8)

        for corner in corners(of: bounds) {
            guard let projected = arView.project(corner) else { return nil }
            points.append(projected)
        }

        guard let first = points.first else { return nil }
        return points.dropFirst().reduce(CGRect(origin: first, size: .zero)) { rect, point in
            rect.union(CGRect(origin: point, size: .zero))
        }
    }

    private static func corners(of bounds: BoundingBox) -> [SIMD3<Float>] {
        [bounds.min.x, bounds.max.x].flatMap { x in
            [bounds.min.y, bounds.max.y].flatMap { y in
                [bounds.min.z, bounds.max.z].map { z in SIMD3<Float>(x, y, z) }
            }
        }
    }

    // Fills while matched, drains faster than it fills so a wobble is forgiving.
    private static func advance(_ progress: Float, isAligned: Bool, deltaTime: Float) -> Float {
        let step = deltaTime / PartConfig.captureDwell
        let next = isAligned ? progress + step : progress - step * PartConfig.captureDwellDecay
        return min(max(next, 0), 1)
    }
}
