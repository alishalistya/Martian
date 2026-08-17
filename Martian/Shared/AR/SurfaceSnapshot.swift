//
//  SurfaceSnapshotService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 10/08/26.
//

import CoreVideo
import CoreImage
import RealityKit

enum SurfaceSnapshot {
    enum SnapshotError: Error { case cropFailed }
    
    static func makeSnapshotTexture(from pixelBuffer: CVPixelBuffer, cropFraction: CGFloat = ColorSensorConfig.snapshotCropFraction) throws -> TextureResource {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let bufferWidth = CVPixelBufferGetWidth(pixelBuffer)
        let bufferHeight = CVPixelBufferGetHeight(pixelBuffer)
        
        // crop persegi di tengah buffer
        let cropSize = CGFloat(min(bufferWidth, bufferHeight)) * cropFraction
        let cropRect = CGRect(
            x: CGFloat(bufferWidth) * 0.5 - cropSize * 0.5,
            y: CGFloat(bufferHeight) * 0.5 - cropSize * 0.5,
            width: cropSize, height: cropSize)
        
        let context = CIContext()
        guard let cgImage = context.createCGImage(ciImage, from: cropRect) else {
            throw SnapshotError.cropFailed
        }
        
        return try TextureResource(image: cgImage, options: .init(semantic: .color))
    }
}
