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
}
