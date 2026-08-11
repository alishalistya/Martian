//
//  RingMaterialFactory.swift
//  Martian
//
//  Created by Filbert Naldo Wijaya on 07/08/26.
//

import RealityKit
internal import UIKit

enum RingMaterialFactory {
    static func makeRingMaterial(color: UIColor) -> UnlitMaterial {
        let size = 256
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(color.cgColor)
            let lineW: CGFloat = 18
            cg.setLineWidth(lineW)
            let inset = lineW / 2 + 10
            cg.strokeEllipse(in: CGRect(x: inset, y: inset,
                                        width: CGFloat(size) - inset * 2,
                                        height: CGFloat(size) - inset * 2))
        }
        var material = UnlitMaterial()
        if let cg = image.cgImage,
           let tex = try? TextureResource(image: cg, options: .init(semantic: .color)) {
            material.color = .init(tint: .white, texture: .init(tex))
        }
        material.blending = .transparent(opacity: 1.0)
        return material
    }

    // Soft radial gradient used as the light "reading spot" on a surface
    static func makeSpotMaterial() -> UnlitMaterial {
        let size = 256
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            let center = CGPoint(x: size / 2, y: size / 2)
            let colors = [UIColor.white.withAlphaComponent(0.95).cgColor,
                          UIColor.white.withAlphaComponent(0.0).cgColor] as CFArray
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                       colors: colors,
                                       locations: [0.0, 1.0])!
            cg.drawRadialGradient(gradient,
                                  startCenter: center, startRadius: 0,
                                  endCenter: center, endRadius: CGFloat(size / 2),
                                  options: [])
        }

        var material = UnlitMaterial()
        if let cg = image.cgImage,
           let texture = try? TextureResource(image: cg, options: .init(semantic: .color)) {
            material.color = .init(tint: .white.withAlphaComponent(0.999), texture: .init(texture))
        } else {
            material.color = .init(tint: .white.withAlphaComponent(0.6))
        }
        material.blending = .transparent(opacity: 1.0)
        return material
    }
}
