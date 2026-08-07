//
//  ColorSamplingService.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import CoreVideo

enum ColorSamplingService {
    // averaging 11x11 pixel in center frame, converting YCbCr to RGB
    static func sampleCenterRGB(_ pixelBuffer: CVPixelBuffer) -> RGBReading {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard
            let yBase    = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0),
            let cbcrBase = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 1)
        else { return RGBReading() }

        let yWidth  = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let yHeight = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let yRow    = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        let cbcrRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 1)
        let yBuf    = yBase.assumingMemoryBound(to: UInt8.self)
        let cbcrBuf = cbcrBase.assumingMemoryBound(to: UInt8.self)

        let cx = yWidth / 2, cy = yHeight / 2, radius = 5
        var sumY = 0, sumCb = 0, sumCr = 0, count = 0
        for y in (cy - radius)...(cy + radius) {
            for x in (cx - radius)...(cx + radius) {
                sumY += Int(yBuf[y * yRow + x])
                let offset = (y / 2) * cbcrRow + (x / 2) * 2
                sumCb += Int(cbcrBuf[offset])
                sumCr += Int(cbcrBuf[offset + 1])
                count += 1
            }
        }

        let Y  = Double(sumY)  / Double(count)
        let Cb = Double(sumCb) / Double(count) - 128.0
        let Cr = Double(sumCr) / Double(count) - 128.0
        let r = Y + 1.402 * Cr
        let g = Y - 0.344136 * Cb - 0.714136 * Cr
        let b = Y + 1.772 * Cb

        func clamp(_ v: Double) -> Int { min(255, max(0, Int(v.rounded()))) }
        return RGBReading(r: clamp(r), g: clamp(g), b: clamp(b))
    }
}
