//
//  RobotVisionEffect.swift
//  Martian
//
//  Draws the world the way the robot's half-built sensor reads it.
//

import CoreImage
import Metal
import RealityKit

/// Filters the rendered frame through RealityKit's post-process callback.
/// SwiftUI's `.grayscale` and `CALayer.filters` both no-op on a Metal-backed
/// `ARView`, so the render callback is the only hook that works.
@MainActor
enum RobotVisionEffect {

    /// What the callback has to remember between frames: the frame the dead
    /// detector stopped on, and how far the grain has crawled. The render thread
    /// is the only one that touches it.
    nonisolated private final class State: @unchecked Sendable {
        var frozen: CIImage?
        var tick: CGFloat = 0
    }

    /// The callback runs on the render thread, so it captures a prebuilt
    /// `CIContext` rather than anything main-actor bound — and building one per
    /// frame would stall the pipeline anyway.
    static func install(on arView: ARView, mode: RobotVisionMode) {
        guard !mode.isIntact else {
            remove(from: arView)
            return
        }
        guard let device = MTLCreateSystemDefaultDevice() else { return }

        let context = CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let grain = CIFilter(name: "CIRandomGenerator")?.outputImage
        let state = State()

        arView.renderCallbacks.postProcess = { frame in
            guard let source = CIImage(mtlTexture: frame.sourceColorTexture) else { return }

            state.tick += 1
            let image = filtered(source, mode: mode, grain: grain, state: state, context: context)
                // CIImage reads a Metal texture bottom-up, so turn it back upright.
                .oriented(.downMirrored)

            let destination = CIRenderDestination(
                width: frame.targetColorTexture.width,
                height: frame.targetColorTexture.height,
                pixelFormat: frame.targetColorTexture.pixelFormat,
                commandBuffer: frame.commandBuffer,
                mtlTextureProvider: { frame.targetColorTexture }
            )
            destination.colorSpace = colorSpace

            _ = try? context.startTask(toRender: image, to: destination)
        }
    }

    static func remove(from arView: ARView) {
        arView.renderCallbacks.postProcess = nil
    }

    // MARK: - The chain

    private nonisolated static func filtered(
        _ source: CIImage,
        mode: RobotVisionMode,
        grain: CIImage?,
        state: State,
        context: CIContext
    ) -> CIImage {
        var image = mode.defect == .frozen ? freeze(source, state: state, context: context) : source

        switch mode.defect {
        case .pixelated: image = pixelated(image)
        case .noise: image = grained(image, grain: grain, tick: state.tick)
        case .frozen, .none: break
        }

        image = colored(image, channels: mode.channels)

        return mode.isDim ? dimmed(image) : image
    }

    /// Without the clear chip nothing measures total light, so the picture the
    /// sensor puts together is short of it. Drawn after the channels, so a lone
    /// red chip reads as dark red rather than an unlit red.
    private nonisolated static func dimmed(_ image: CIImage) -> CIImage {
        image.applyingFilter("CIExposureAdjust", parameters: [
            kCIInputEVKey: RobotVisionConfig.dimExposure
        ])
    }

    /// What the filter chips let through. None of them in is brightness only;
    /// some of them is those channels alone, so a single red chip paints the
    /// room red; all three is the world as it really is.
    private nonisolated static func colored(_ image: CIImage, channels: ColorChannels) -> CIImage {
        if channels.isEmpty {
            return image.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
        }
        guard channels != .all else { return image }

        return image.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: channels.contains(.red) ? 1 : 0, y: 0, z: 0, w: 0),
            "inputGVector": CIVector(x: 0, y: channels.contains(.green) ? 1 : 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: channels.contains(.blue) ? 1 : 0, w: 0)
        ])
    }

    /// The first frame the callback sees, held for as long as the visor is up.
    /// It is copied out of the texture rather than referenced: the drawable it
    /// came from is handed back to the pool the moment this frame is done.
    private nonisolated static func freeze(
        _ source: CIImage,
        state: State,
        context: CIContext
    ) -> CIImage {
        if let frozen = state.frozen { return frozen }

        guard let snapshot = context.createCGImage(source, from: source.extent) else { return source }
        let frozen = CIImage(cgImage: snapshot)
        state.frozen = frozen
        return frozen
    }

    // Chunky cells and few levels per channel: the 8-bit read of a broken bus.
    private nonisolated static func pixelated(_ image: CIImage) -> CIImage {
        let center = CIVector(x: image.extent.midX, y: image.extent.midY)

        return image
            .applyingFilter("CIPixellate", parameters: [
                kCIInputCenterKey: center,
                kCIInputScaleKey: RobotVisionConfig.pixelSize
            ])
            .applyingFilter("CIColorPosterize", parameters: [
                "inputLevels": RobotVisionConfig.posterizeLevels
            ])
            .cropped(to: image.extent)
    }

    /// Grain over the frame, crawling with `tick` so it never sits still. The
    /// noise is scaled into its own alpha rather than laid over at a lower one,
    /// because Core Image reads a composite's colours as premultiplied.
    private nonisolated static func grained(_ image: CIImage, grain: CIImage?, tick: CGFloat) -> CIImage {
        guard let grain else { return image }

        let opacity = RobotVisionConfig.grainOpacity
        let drift = CGAffineTransform(
            translationX: tick.truncatingRemainder(dividingBy: 512),
            y: (tick * 7).truncatingRemainder(dividingBy: 512)
        )

        let speckle = grain
            .transformed(by: drift)
            .cropped(to: image.extent)
            .applyingFilter("CIColorControls", parameters: [
                kCIInputSaturationKey: 0,
                kCIInputContrastKey: RobotVisionConfig.grainContrast
            ])
            .applyingFilter("CIColorMatrix", parameters: [
                "inputRVector": CIVector(x: opacity, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: opacity, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: opacity, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: opacity)
            ])

        return speckle.composited(over: image)
    }
}
