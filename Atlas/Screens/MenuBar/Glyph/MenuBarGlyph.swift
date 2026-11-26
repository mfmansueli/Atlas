//
//  MenuBarGlyph.swift
//  Atlas
//

import AppKit

/// The menu bar icon (board 46, 26 Nov): the app icon's globe drawn from
/// `AtlasMarkGeometry`, thicker so it reads at 18 pt and without the back
/// halves, in one colour as a template image so macOS tints it for light
/// and dark menu bars. Each frame is a bitmap at @2x, drawn once with Core
/// Graphics; the working loop's 84 frames are drawn ahead by
/// `loopImages(size:)`.
enum MenuBarGlyph {
    typealias Geometry = AtlasMarkGeometry
    typealias Mark = AtlasMarkGeometry.MenuBar

    /// The menu bar's size, in points.
    static var size: CGFloat {
        Mark.pointSize
    }

    /// The pixels per point of every frame.
    static let scale: CGFloat = 2

    /// `state` at rest; Working with its stretch in front.
    static func image(for state: MenuBarIconState, size: CGFloat = size) -> NSImage {
        image(for: .still(state), size: size)
    }

    /// One frame as a template image `size` points square.
    static func image(for frame: MenuBarGlyphFrame, size: CGFloat = size) -> NSImage {
        let pixels = max(1, Int((size * scale).rounded()))
        let image = NSImage(size: NSSize(width: size, height: size))
        if let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) {
            // Icon space: origin at the centre, 1024 across, y down.
            context.translateBy(x: CGFloat(pixels) / 2, y: CGFloat(pixels) / 2)
            context.scaleBy(x: CGFloat(pixels) / Geometry.canvas, y: -CGFloat(pixels) / Geometry.canvas)
            draw(frame, in: context)
            if let bitmap = context.makeImage() {
                let rep = NSBitmapImageRep(cgImage: bitmap)
                rep.size = image.size
                image.addRepresentation(rep)
            }
        }
        image.isTemplate = true
        image.accessibilityDescription = frame.state.accessibilityLabel
        return image
    }

    /// The steady working loop's frames, in order.
    static func loopImages(size: CGFloat = size) -> [NSImage] {
        (0..<MenuBarWorkingLoop.frameCount).map { image(for: .loop(frame: $0), size: size) }
    }

    // MARK: - Drawing

    /// Draws `frame` into a context in icon space (origin at the centre,
    /// 1024 units across, y down).
    static func draw(_ frame: MenuBarGlyphFrame, in context: CGContext) {
        context.setStrokeColor(ink)
        context.setFillColor(ink)
        context.setLineCap(.round)
        switch frame.state {
        case .idle:
            inLayer(context) { drawGlobe(in: $0, star: frame) }
        case .working:
            drawWorking(frame, in: context)
        case .needsYou:
            inLayer(context) { drawGlobe(in: $0, star: frame.starScale > 0 ? frame : nil, hole: frame.dotScale) }
            if frame.dotScale > 0 {
                context.addPath(Geometry.circle(radius: Mark.needsYouDotRadius * frame.dotScale, center: Geometry.starCenter))
                context.fillPath()
            }
        case .paused:
            inLayer(context, alpha: frame.glyphOpacity) { drawGlobe(in: $0, star: frame) }
            for bar in Mark.pauseBars {
                context.addPath(CGPath(
                    roundedRect: bar, cornerWidth: Mark.pauseBarRadius, cornerHeight: Mark.pauseBarRadius, transform: nil
                ))
            }
            context.fillPath()
        case .cantConnect:
            inLayer(context) {
                drawGlobe(in: $0, star: frame)
                $0.setBlendMode(.clear)
                strokeSlash(width: Mark.slashCutWidth, in: $0)
            }
            strokeSlash(width: Mark.slashWidth, in: context)
        }
    }

    /// The globe dimmed with the band's back half (only outside r 376),
    /// then the stretch behind and in front, then the star at full
    /// strength.
    private static func drawWorking(_ frame: MenuBarGlyphFrame, in context: CGContext) {
        let stretch = frame.stretch
        inLayer(context, alpha: frame.glyphOpacity) { layer in
            let back = Mark.workingBackOpacityFactor * (stretch?.backBand ?? 1)
            if back > 0 {
                layer.saveGState()
                AtlasIconDrawing.clipOutside(radius: Mark.workingBackOutside, in: layer)
                layer.setAlpha(back)
                stroke(Geometry.half(.back, of: Geometry.band), width: Mark.workingBackWidth, in: layer)
                layer.restoreGState()
            }
            drawGlobe(in: layer, star: nil)
        }
        if let stretch, stretch.opacity > 0 {
            context.saveGState()
            AtlasIconDrawing.clipOutside(radius: Mark.workingBackOutside, in: context)
            strokeStretch(stretch, on: .back, in: context)
            context.restoreGState()
            strokeStretch(stretch, on: .front, in: context)
        }
        fillStar(frame, in: context)
    }

    private static func strokeStretch(_ stretch: MenuBarGlyphFrame.Stretch, on half: GlobeBand.Half, in context: CGContext) {
        let band = Geometry.band
        for segment in Mark.Loop.segments {
            let ranges = MenuBarWorkingLoop.ranges(segment, on: half, at: stretch.time, clip: stretch.clip)
            guard !ranges.isEmpty else { continue }
            let opacity = segment.opacity * stretch.opacity * (half == .back ? Mark.Loop.backOpacityFactor : 1)
            context.saveGState()
            context.setAlpha(opacity)
            for range in ranges {
                stroke(
                    band.path(half, from: range.lowerBound, to: range.upperBound),
                    width: half == .front ? segment.frontWidth : segment.backWidth, in: context
                )
            }
            context.restoreGState()
        }
    }

    /// The rim (cut by the band and the thin orbit, and by Needs you's
    /// hole), the thin orbit's front half (cut by the band), the band's
    /// front half and, when given, the star as `star` has it.
    private static func drawGlobe(in context: CGContext, star: MenuBarGlyphFrame?, hole: CGFloat = 0) {
        inLayer(context) { rim in
            stroke(Geometry.circle(radius: Geometry.globeRadius), width: Mark.rimWidth, in: rim)
            rim.setBlendMode(.clear)
            stroke(Geometry.half(.front, of: Geometry.band), width: Mark.bandCutWidth, in: rim)
            stroke(Geometry.half(.front, of: Geometry.thinOrbit), width: Mark.thinOrbitCutWidth, in: rim)
            if hole > 0 {
                rim.addPath(Geometry.circle(radius: Mark.needsYouHoleRadius * hole, center: Geometry.starCenter))
                rim.fillPath()
            }
        }
        inLayer(context) { orbit in
            stroke(Geometry.half(.front, of: Geometry.thinOrbit), width: Mark.thinOrbitWidth, in: orbit)
            orbit.setBlendMode(.clear)
            stroke(Geometry.half(.front, of: Geometry.band), width: Mark.bandCutWidth, in: orbit)
        }
        stroke(Geometry.half(.front, of: Geometry.band), width: Mark.bandWidth, in: context)
        if let star {
            fillStar(star, in: context)
        }
    }

    private static func fillStar(_ frame: MenuBarGlyphFrame, in context: CGContext) {
        guard frame.starScale > 0 else { return }
        context.addPath(Geometry.star(scale: Mark.starScale * frame.starScale, rotation: frame.starRotation))
        context.fillPath()
    }

    private static func strokeSlash(width: CGFloat, in context: CGContext) {
        context.move(to: Mark.slashStart)
        context.addLine(to: Mark.slashEnd)
        context.setLineWidth(width)
        context.strokePath()
    }

    private static func stroke(_ path: CGPath, width: CGFloat, in context: CGContext) {
        context.addPath(path)
        context.setLineWidth(width)
        context.strokePath()
    }

    /// Draws `body` as one group at `alpha`, so overlapping parts don't
    /// add up and a clear blend only cuts the group.
    private static func inLayer(_ context: CGContext, alpha: CGFloat = 1, _ body: (CGContext) -> Void) {
        context.saveGState()
        context.setAlpha(alpha)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.setAlpha(1)
        body(context)
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// Any opaque colour: a template image keeps only the alpha.
    private static let ink = CGColor(gray: 0, alpha: 1)
}
