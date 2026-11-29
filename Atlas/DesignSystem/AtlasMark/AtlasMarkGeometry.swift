//
//  AtlasMarkGeometry.swift
//  Atlas
//

import CoreGraphics
import Foundation

/// The one geometry of Atlas's mark (the icon board, 26 Nov): every
/// place that draws the globe — the app icon's preview, the welcome
/// header, the menu bar glyph — reads its numbers and paths here and
/// copies none. Units are the icon's 1024 square with the origin at its
/// centre and y pointing down, as the layer SVGs in
/// `design/Atlas-icon-final/camadas-svg` have them. Paths are
/// `CGPath`s, so Core Graphics strokes them as they are and SwiftUI wraps
/// them in `Path(_:)`.
enum AtlasMarkGeometry {
    /// The icon's side.
    static let canvas: CGFloat = 1024

    // MARK: - Background

    /// An sRGB colour as 0…1 components.
    struct RGB: Hashable, Sendable {
        let red: CGFloat
        let green: CGFloat
        let blue: CGFloat

        init(hex: UInt32) {
            red = CGFloat((hex >> 16) & 0xFF) / 255
            green = CGFloat((hex >> 8) & 0xFF) / 255
            blue = CGFloat(hex & 0xFF) / 255
        }

        func cgColor(alpha: CGFloat = 1) -> CGColor {
            CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha)
        }
    }

    /// The background, a vertical gradient top → bottom: #1FC2FF → #0A5CF2.
    static let backgroundLight = (top: RGB(hex: 0x1FC2FF), bottom: RGB(hex: 0x0A5CF2))
    /// In dark appearance: #1590E8 → #0A3FB8.
    static let backgroundDark = (top: RGB(hex: 0x1590E8), bottom: RGB(hex: 0x0A3FB8))

    // MARK: - Globe

    /// The globe's glass and rim.
    static let globeRadius: CGFloat = 300
    /// The glass: white at 35%.
    static let glassOpacity: CGFloat = 0.35
    /// The glass's shine: a white radial glow centred here, 42% → 0.
    static let shineCenter = CGPoint(x: -110, y: -130)
    static let shineRadius: CGFloat = 330
    static let shineOpacity: CGFloat = 0.42
    /// The rim's stroke.
    static let rimWidth: CGFloat = 16

    /// The meridian: an ellipse rx 128 × ry 300 turned −14°, clipped just
    /// inside the rim.
    static let meridianRadii = CGSize(width: 128, height: 300)
    static let meridianRotation: CGFloat = -14
    static let meridianWidth: CGFloat = 22
    static let meridianClipRadius: CGFloat = 293

    // MARK: - Band and thin orbit

    /// The band: rx 440 × ry 130, turned −24°, round caps. Its lower half
    /// is in front of the globe.
    static let band = GlobeBand(rx: 440, ry: 130, rotation: -24)
    static let bandWidth: CGFloat = 64
    /// The thin orbit: rx 380 × ry 82, turned 38°.
    static let thinOrbit = GlobeBand(rx: 380, ry: 82, rotation: 38)
    static let thinOrbitWidth: CGFloat = 32
    /// The back halves show only outside this circle.
    static let backHalvesOutside: CGFloat = 322

    /// What the band's front half cuts out of the globe and the thin orbit.
    static let bandCutWidth: CGFloat = 96
    /// What the thin orbit's front half cuts out of the globe.
    static let thinOrbitCutWidth: CGFloat = 56

    // MARK: - Star

    /// The four-pointed star's centre.
    static let starCenter = CGPoint(x: 310, y: -320)

    /// The star, 96 units across, centred on the origin (place it with
    /// `starCenter`): `M0 -48 C7 -11 11 -7 48 0 C11 7 7 11 0 48 C-7 11 -11
    /// 7 -48 0 C-11 -7 -7 -11 0 -48 Z`.
    static var starPath: CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: -48))
        path.addCurve(to: CGPoint(x: 48, y: 0), control1: CGPoint(x: 7, y: -11), control2: CGPoint(x: 11, y: -7))
        path.addCurve(to: CGPoint(x: 0, y: 48), control1: CGPoint(x: 11, y: 7), control2: CGPoint(x: 7, y: 11))
        path.addCurve(to: CGPoint(x: -48, y: 0), control1: CGPoint(x: -7, y: 11), control2: CGPoint(x: -11, y: 7))
        path.addCurve(to: CGPoint(x: 0, y: -48), control1: CGPoint(x: -11, y: -7), control2: CGPoint(x: -7, y: -11))
        path.closeSubpath()
        return path
    }

    /// The star at its place, scaled by `scale` and turned by `rotation`
    /// degrees about its own centre.
    static func star(scale: CGFloat = 1, rotation: CGFloat = 0, center: CGPoint = starCenter) -> CGPath {
        var transform = CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: rotation * .pi / 180)
            .scaledBy(x: scale, y: scale)
        return starPath.copy(using: &transform) ?? starPath
    }

    // MARK: - Paths

    /// A circle on the origin.
    static func circle(radius: CGFloat, center: CGPoint = .zero) -> CGPath {
        CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil)
    }

    /// An exact half of `ellipse` as SVG's arc draws it: the front half
    /// from its left end under the centre to its right end, the back half
    /// from the right end over the top to the left. `scaleY` opens it (the
    /// welcome header's orbit) and `extraRotation` leans it, in degrees.
    static func half(_ half: GlobeBand.Half, of ellipse: GlobeBand, scaleY: CGFloat = 1, extraRotation: CGFloat = 0) -> CGPath {
        let path = CGMutablePath()
        let transform = CGAffineTransform(rotationAngle: (ellipse.rotation + extraRotation) * .pi / 180)
            .scaledBy(x: ellipse.rx, y: ellipse.ry * scaleY)
        switch half {
        case .front:
            path.addArc(center: .zero, radius: 1, startAngle: .pi, endAngle: 0, clockwise: true, transform: transform)
        case .back:
            path.addArc(center: .zero, radius: 1, startAngle: 0, endAngle: -.pi, clockwise: true, transform: transform)
        }
        return path
    }

    /// The meridian ellipse, `rx` wide (128 in the icon; the welcome
    /// header turns it), turned −14°.
    static func meridian(rx: CGFloat = meridianRadii.width) -> CGPath {
        var transform = CGAffineTransform(rotationAngle: meridianRotation * .pi / 180)
        let rect = CGRect(x: -rx, y: -meridianRadii.height, width: rx * 2, height: meridianRadii.height * 2)
        return CGPath(ellipseIn: rect, transform: &transform)
    }

    /// The square, centred, for even-odd "outside of" clips.
    static let square = CGRect(x: -canvas / 2, y: -canvas / 2, width: canvas, height: canvas)
}
