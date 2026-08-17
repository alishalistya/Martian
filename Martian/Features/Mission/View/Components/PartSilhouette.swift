//
//  PartSilhouette.swift
//  Martian
//
//  The part's own outline, traced from its mesh, drawn for the user to line up with.
//

import SwiftUI

struct PartSilhouette: Shape {

    // Unit-space contours from `MeshSilhouette`; empty draws a plain frame instead.
    let contours: [[CGPoint]]

    func path(in rect: CGRect) -> Path {
        let box = rect.squareInset
        guard !contours.isEmpty else { return Self.placeholder(in: box) }

        var path = Path()
        for contour in contours where contour.count > 1 {
            path.move(to: box.point(contour[0]))
            for point in contour.dropFirst() {
                path.addLine(to: box.point(point))
            }
            if contour.first == contour.last { path.closeSubpath() }
        }
        return path
    }

    // Shown while a part is still being traced, or if its mesh could not be read.
    private static func placeholder(in box: CGRect) -> Path {
        Path(roundedRect: box.insetBy(dx: box.width * 0.15, dy: box.height * 0.15),
             cornerRadius: box.width * 0.08)
    }
}

private extension CGRect {

    // The largest centred square, so the outline keeps its proportions.
    var squareInset: CGRect {
        let side = min(width, height)
        return CGRect(x: midX - side / 2, y: midY - side / 2, width: side, height: side)
    }

    func point(_ unit: CGPoint) -> CGPoint {
        CGPoint(x: minX + unit.x * width, y: minY + unit.y * height)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        PartSilhouette(contours: [])
            .stroke(Color.white, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            .frame(width: 120, height: 120)
    }
}
