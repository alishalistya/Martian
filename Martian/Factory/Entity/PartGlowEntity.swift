//
//  PartGlowEntity.swift
//  Martian
//
//  The accent haze a scattered part floats in. Geometry only — no per-state
//  appearance, and deliberately outside the part's measured content.
//

import CoreGraphics
import RealityKit
import UIKit

enum PartGlowEntity {

    // Matches `Palette.accentDefault` (0x50E67F).
    private static let tint = UIColor(red: 0x50 / 255, green: 0xE6 / 255, blue: 0x7F / 255, alpha: 1)

    /// A camera-facing plane carrying a radial fade, sized off the part.
    static func make(size: Float) -> Entity? {
        guard let falloff else { return nil }

        var material = UnlitMaterial(color: tint)
        material.blending = .transparent(
            opacity: .init(scale: PartConfig.glowOpacity, texture: .init(falloff))
        )

        let plane = ModelEntity(
            mesh: .generatePlane(width: size, height: size),
            materials: [material]
        )
        plane.name = PartComponent.Part.glow.rawValue
        plane.components.set(BillboardComponent())
        return plane
    }

    /// One greyscale radial ramp, built once and shared: opaque at the centre,
    /// clear at the rim. It drives the material's opacity, not its colour.
    private static let falloff: TextureResource? = {
        let side = 256
        let space = CGColorSpaceCreateDeviceGray()

        guard let context = CGContext(
            data: nil,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side,
            space: space,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ),
        let ramp = CGGradient(
            colorsSpace: space,
            colors: [CGColor(gray: 1, alpha: 1), CGColor(gray: 0, alpha: 1)] as CFArray,
            locations: [0, 1]
        ) else { return nil }

        let centre = CGPoint(x: side / 2, y: side / 2)
        context.drawRadialGradient(
            ramp,
            startCenter: centre,
            startRadius: 0,
            endCenter: centre,
            endRadius: CGFloat(side) / 2,
            options: []
        )

        guard let image = context.makeImage() else { return nil }
        return try? TextureResource(image: image, options: .init(semantic: .scalar))
    }()
}
