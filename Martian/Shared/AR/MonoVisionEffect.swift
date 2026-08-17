//
//  MonoVisionEffect.swift
//  Martian
//
//  Drains the colour out of everything the ARView renders.
//

import CoreImage
import Metal
import RealityKit

/// Desaturates the rendered frame through RealityKit's post-process callback.
/// SwiftUI's `.grayscale` and `CALayer.filters` both no-op on a Metal-backed
/// `ARView`, so the render callback is the only hook that works.
@MainActor
enum MonoVisionEffect {

    /// The callback runs on the render thread, so it captures a prebuilt
    /// `CIContext` rather than anything main-actor bound — and building one per
    /// frame would stall the pipeline anyway.
    static func install(on arView: ARView) {
        guard let device = MTLCreateSystemDefaultDevice() else { return }

        let context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        arView.renderCallbacks.postProcess = { frame in
            guard let source = CIImage(mtlTexture: frame.sourceColorTexture) else { return }

            // CIImage reads a Metal texture bottom-up, so turn it back upright.
            let mono = source
                .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
                .oriented(.downMirrored)

            let destination = CIRenderDestination(
                width: frame.targetColorTexture.width,
                height: frame.targetColorTexture.height,
                pixelFormat: frame.targetColorTexture.pixelFormat,
                commandBuffer: frame.commandBuffer,
                mtlTextureProvider: { frame.targetColorTexture }
            )
            destination.colorSpace = colorSpace

            _ = try? context.startTask(toRender: mono, to: destination)
        }
    }

    static func remove(from arView: ARView) {
        arView.renderCallbacks.postProcess = nil
    }
}
