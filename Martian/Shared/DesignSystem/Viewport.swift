//
//  Viewport.swift
//  Martian
//
//  Viewport-derived layout environment: the window's size, and the one factor
//  that resizes the design's fixed point values to fit it.
//

import SwiftUI

/// Multiplier that resizes metrics authored against a large iPad in landscape.
struct LayoutScale: Equatable {
    /// The short edge the design's point values were drawn against.
    static let referenceShortEdge: CGFloat = 820

    /// Clamped so a phone stays legible and a big iPad doesn't turn cartoonish.
    static let bounds: ClosedRange<CGFloat> = 0.45 ... 1.15

    /// Nothing is drawn smaller than this, however small the device.
    static let minimumTypeSize: CGFloat = 11

    var factor: CGFloat

    init(factor: CGFloat = 1) {
        self.factor = factor
    }

    // Keyed off the short edge, so a rotation and a smaller device read alike.
    init(viewport: CGSize) {
        let shortEdge = min(viewport.width, viewport.height)
        guard shortEdge > 0 else {
            factor = 1
            return
        }

        let raw = shortEdge / Self.referenceShortEdge
        factor = min(max(raw, Self.bounds.lowerBound), Self.bounds.upperBound)
    }

    func callAsFunction(_ value: CGFloat) -> CGFloat {
        value * factor
    }

    /// Strokes scale too, but never thin out below a visible hairline.
    func stroke(_ value: CGFloat) -> CGFloat {
        max(value * factor, 1)
    }

    /// Touch targets grow with the device, but never below the 44pt minimum —
    /// at phone scale a control drawn to the design's metrics is half that.
    func tapTarget(_ value: CGFloat = DesignTokens.Size.minTapTarget) -> CGFloat {
        max(value * factor, DesignTokens.Size.minTapTarget)
    }

    /// Type shrinks more slowly than layout does — the square root of the same
    /// factor — so a phone gets a smaller card rather than an unreadable one.
    func type(_ value: CGFloat) -> CGFloat {
        max(value * factor.squareRoot(), Self.minimumTypeSize)
    }
}

private struct LayoutScaleKey: EnvironmentKey {
    static let defaultValue = LayoutScale()
}

private struct ViewportSizeKey: EnvironmentKey {
    static let defaultValue = CGSize.zero
}

extension EnvironmentValues {
    var layoutScale: LayoutScale {
        get { self[LayoutScaleKey.self] }
        set { self[LayoutScaleKey.self] = newValue }
    }

    /// The whole window, safe areas included — the same box `ARView.bounds` reports.
    var viewportSize: CGSize {
        get { self[ViewportSizeKey.self] }
        set { self[ViewportSizeKey.self] = newValue }
    }
}

/// Measures the window once and publishes both values to everything below.
private struct ViewportMeasure: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            let viewport = CGSize(
                width: geo.size.width + insets.leading + insets.trailing,
                height: geo.size.height + insets.top + insets.bottom
            )

            content
                .frame(width: geo.size.width, height: geo.size.height)
                .environment(\.layoutScale, LayoutScale(viewport: viewport))
                .environment(\.viewportSize, viewport)
        }
    }
}

extension View {
    func measureViewport() -> some View {
        modifier(ViewportMeasure())
    }
}
