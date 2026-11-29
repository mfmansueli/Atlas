//
//  AtlasIconDrawing.swift
//  Atlas
//

import CoreGraphics

/// Draws the still app icon from `AtlasMarkGeometry`, flat, as the eight
/// layer SVGs stack in `Atlas.icon` (back orbit and band; glass, shine,
/// meridian and rim; thin orbit, band and star), without Icon Composer's
/// glass. For previews, the pixel check against `Atlas-1024.png` and the
/// places that show the icon at a size of their own.
enum AtlasIconDrawing {
    typealias Geometry = AtlasMarkGeometry

    /// Draws the whole icon, background included, filling `rect` of a
    /// y-up context (an `NSImage` or `CGContext` as made).
    static func draw(in context: CGContext, rect: CGRect, isDark: Bool = false, background: Bool = true) {
        context.saveGState()
        context.translateBy(x: rect.midX, y: rect.midY)
        let scale = min(rect.width, rect.height) / Geometry.canvas
        context.scaleBy(x: scale, y: -scale)
        drawInIconSpace(context, isDark: isDark, background: background)
        context.restoreGState()
    }

    /// Draws into a context already in icon space: origin at the centre,
    /// 1024 units across, y down.
    static func drawInIconSpace(_ context: CGContext, isDark: Bool = false, background: Bool = true) {
        if background {
            drawBackground(context, isDark: isDark)
        }
        drawBackHalves(context)
        drawGlobe(context)
        drawFront(context)
    }

    static func drawBackground(_ context: CGContext, isDark: Bool) {
        let colors = isDark ? Geometry.backgroundDark : Geometry.backgroundLight
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [colors.top.cgColor(), colors.bottom.cgColor()] as CFArray, locations: [0, 1]
        ) else { return }
        let square = Geometry.square
        context.saveGState()
        context.clip(to: square)
        context.drawLinearGradient(
            gradient, start: CGPoint(x: 0, y: square.minY), end: CGPoint(x: 0, y: square.maxY), options: []
        )
        context.restoreGState()
    }

    /// The thin orbit's and the band's back halves, only outside r 322.
    static func drawBackHalves(_ context: CGContext) {
        context.saveGState()
        clipOutside(radius: Geometry.backHalvesOutside, in: context)
        context.setStrokeColor(white)
        context.setLineCap(.round)
        stroke(Geometry.half(.back, of: Geometry.thinOrbit), width: Geometry.thinOrbitWidth, in: context)
        stroke(Geometry.half(.back, of: Geometry.band), width: Geometry.bandWidth, in: context)
        context.restoreGState()
    }

    /// Glass, shine, meridian and rim, cut where the band's and the thin
    /// orbit's front halves pass.
    static func drawGlobe(_ context: CGContext) {
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.addPath(Geometry.circle(radius: Geometry.globeRadius))
        context.setFillColor(white.copy(alpha: Geometry.glassOpacity) ?? white)
        context.fillPath()
        drawShine(context)
        context.saveGState()
        context.addPath(Geometry.circle(radius: Geometry.meridianClipRadius))
        context.clip()
        context.setStrokeColor(white)
        stroke(Geometry.meridian(), width: Geometry.meridianWidth, in: context)
        context.restoreGState()
        context.setStrokeColor(white)
        stroke(Geometry.circle(radius: Geometry.globeRadius), width: Geometry.rimWidth, in: context)
        context.setBlendMode(.clear)
        context.setLineCap(.round)
        stroke(Geometry.half(.front, of: Geometry.band), width: Geometry.bandCutWidth, in: context)
        stroke(Geometry.half(.front, of: Geometry.thinOrbit), width: Geometry.thinOrbitCutWidth, in: context)
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// The thin orbit's front half (cut where the band crosses it), the
    /// band's front half and the star.
    static func drawFront(_ context: CGContext) {
        context.saveGState()
        context.setLineCap(.round)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.setStrokeColor(white)
        stroke(Geometry.half(.front, of: Geometry.thinOrbit), width: Geometry.thinOrbitWidth, in: context)
        context.setBlendMode(.clear)
        stroke(Geometry.half(.front, of: Geometry.band), width: Geometry.bandCutWidth, in: context)
        context.endTransparencyLayer()
        context.setStrokeColor(white)
        stroke(Geometry.half(.front, of: Geometry.band), width: Geometry.bandWidth, in: context)
        context.addPath(Geometry.star())
        context.setFillColor(white)
        context.fillPath()
        context.restoreGState()
    }

    private static func drawShine(_ context: CGContext) {
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [white.copy(alpha: Geometry.shineOpacity) ?? white, white.copy(alpha: 0) ?? white] as CFArray,
            locations: [0, 1]
        ) else { return }
        context.saveGState()
        context.addPath(Geometry.circle(radius: Geometry.globeRadius))
        context.clip()
        context.drawRadialGradient(
            gradient, startCenter: Geometry.shineCenter, startRadius: 0,
            endCenter: Geometry.shineCenter, endRadius: Geometry.shineRadius, options: []
        )
        context.restoreGState()
    }

    /// Clips to everything outside the circle of `radius`.
    static func clipOutside(radius: CGFloat, in context: CGContext) {
        context.addRect(Geometry.square.insetBy(dx: -Geometry.canvas, dy: -Geometry.canvas))
        context.addPath(Geometry.circle(radius: radius))
        context.clip(using: .evenOdd)
    }

    private static func stroke(_ path: CGPath, width: CGFloat, in context: CGContext) {
        context.addPath(path)
        context.setLineWidth(width)
        context.strokePath()
    }

    private static let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
}
