//
//  SurfaceSnapshotService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 10/08/26.
//

import CoreVideo
import CoreImage
import RealityKit
import UIKit

enum SurfaceSnapshot {
    enum SnapshotError: Error { case cropFailed }

    static func makeSnapshotTexture(
        from pixelBuffer: CVPixelBuffer,
        orientation: UIInterfaceOrientation,
        cropFraction: CGFloat = ColorSensorConfig.snapshotCropFraction
    ) throws -> TextureResource {
        // ARKit hands over a landscape-right buffer whatever the device is doing,
        // so the crop is turned upright before it is taken.
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
            .oriented(cgOrientation(for: orientation))
        let extent = ciImage.extent

        // crop persegi di tengah buffer
        let cropSize = min(extent.width, extent.height) * cropFraction
        let cropRect = CGRect(
            x: extent.midX - cropSize * 0.5,
            y: extent.midY - cropSize * 0.5,
            width: cropSize, height: cropSize)

        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: cropRect) else {
            throw SnapshotError.cropFailed
        }

        return try TextureResource(image: cgImage, options: .init(semantic: .color))
    }

    private static func cgOrientation(for orientation: UIInterfaceOrientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .landscapeRight: .up
        case .landscapeLeft: .down
        case .portrait: .right
        case .portraitUpsideDown: .left
        default: .up
        }
    }
}
