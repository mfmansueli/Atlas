//
//  WelcomeMarkDrawing.swift
//  Atlas
//

import CoreGraphics

/// Draws the welcome header's mark as `WelcomeMotion` places it, in Core
/// Graphics, layer for layer as `AtlasIconDrawing` draws the still icon
/// (back halves; glass, shine, meridians and rim; thin orbit, band and
/// star), plus the tiles and the star's halo. At rest it draws exactly
/// the icon. Into a context already in icon space: origin at the centre,
/// 1024 units across, y down. The paths that never move are built once.
enum WelcomeMarkDrawing {
    typealias Geometry = AtlasMarkGeometry
    typealias Welcome = AtlasMarkGeometry.Welcome

    static func draw(_ motion: WelcomeMotion, in context: CGContext) {
        let orbit = motion.orbit
        let orbitFront: CGPath, orbitBack: CGPath
        if orbit == .rest {
            orbitFront = restingOrbitFront
            orbitBack = restingOrbitBack
        } else {
            orbitFront = Geometry.half(.front, of: Geometry.thinOrbit, scaleY: orbit.openness, extraRotation: orbit.lean)
            orbitBack = Geometry.half(.back, of: Geometry.thinOrbit, scaleY: orbit.openness, extraRotation: orbit.lean)
        }
        let tiles = motion.tiles
        drawBack(context, orbitBack: orbitBack, tiles: tiles.filter { !$0.isFront })
        drawGlobe(context, meridians: motion.meridians, orbitFront: orbitFront)
        drawFront(context, orbitFront: orbitFront, tiles: tiles.filter(\.isFront), star: motion.star)
    }

    // MARK: - Layers

    /// The thin orbit's and the band's back halves, and the tiles riding
    /// the back half at 60%: only outside r 322, so the globe hides them.
    private static func drawBack(_ context: CGContext, orbitBack: CGPath, tiles: [WelcomeMotion.Tile]) {
        context.saveGState()
        AtlasIconDrawing.clipOutside(radius: Geometry.backHalvesOutside, in: context)
        context.setStrokeColor(white)
        context.setLineCap(.round)
        stroke(orbitBack, width: Geometry.thinOrbitWidth, in: context)
        stroke(bandBack, width: Geometry.bandWidth, in: context)
        if !tiles.isEmpty {
            context.setAlpha(Welcome.backTileOpacity)
            fill(tiles, in: context)
        }
        context.restoreGState()
    }

    /// Glass, shine, the meridians and the rim, cut where the band's and
    /// the thin orbit's front halves pass.
    private static func drawGlobe(_ context: CGContext, meridians: [WelcomeMotion.Meridian], orbitFront: CGPath) {
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.addPath(globe)
        context.setFillColor(white.copy(alpha: Geometry.glassOpacity) ?? white)
        context.fillPath()
        drawShine(context)
        context.saveGState()
        context.addPath(meridianClip)
        context.clip()
        for meridian in meridians where meridian.opacity > 0 {
            context.setStrokeColor(white.copy(alpha: CGFloat(meridian.opacity)) ?? white)
            stroke(Geometry.meridian(rx: CGFloat(meridian.rx)), width: meridian.width, in: context)
        }
        context.restoreGState()
        context.setStrokeColor(white)
        stroke(globe, width: Geometry.rimWidth, in: context)
        context.setBlendMode(.clear)
        context.setLineCap(.round)
        stroke(bandFront, width: Geometry.bandCutWidth, in: context)
        stroke(orbitFront, width: Geometry.thinOrbitCutWidth, in: context)
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// The thin orbit's front half (cut where the band crosses it), the
    /// band's front half with its tiles, and the star with its halo.
    private static func drawFront(_ context: CGContext, orbitFront: CGPath, tiles: [WelcomeMotion.Tile], star: WelcomeMotion.Star) {
        context.saveGState()
        context.setLineCap(.round)
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.setStrokeColor(white)
        stroke(orbitFront, width: Geometry.thinOrbitWidth, in: context)
        context.setBlendMode(.clear)
        stroke(bandFront, width: Geometry.bandCutWidth, in: context)
        context.endTransparencyLayer()
        context.setStrokeColor(white)
        stroke(bandFront, width: Geometry.bandWidth, in: context)
        fill(tiles, in: context)
        drawStar(context, star: star)
        context.restoreGState()
    }

    private static func drawShine(_ context: CGContext) {
        guard let shineGradient else { return }
        context.saveGState()
        context.addPath(globe)
        context.clip()
        context.drawRadialGradient(
            shineGradient, startCenter: Geometry.shineCenter, startRadius: 0,
            endCenter: Geometry.shineCenter, endRadius: Geometry.shineRadius, options: []
        )
        context.restoreGState()
    }

    /// Each tile at its place on the band, as wide as the band's curve lets
    /// it face you; a sliver at the ends isn't drawn.
    private static func fill(_ tiles: [WelcomeMotion.Tile], in context: CGContext) {
        context.setFillColor(tileColor)
        for tile in tiles where abs(tile.widthScale) > 0.01 {
            context.saveGState()
            context.rotate(by: CGFloat(Geometry.band.rotation) * .pi / 180)
            context.translateBy(x: CGFloat(tile.x), y: CGFloat(tile.y))
            context.scaleBy(x: CGFloat(abs(tile.widthScale)), y: 1)
            context.addPath(tileShape)
            context.fillPath()
            context.restoreGState()
        }
    }

    private static func drawStar(_ context: CGContext, star: WelcomeMotion.Star) {
        context.saveGState()
        context.translateBy(x: Geometry.starCenter.x, y: Geometry.starCenter.y)
        if star.haloOpacity > 0, let haloGradient {
            context.saveGState()
            context.setAlpha(CGFloat(star.haloOpacity))
            context.scaleBy(x: CGFloat(star.haloScale), y: CGFloat(star.haloScale))
            context.drawRadialGradient(
                haloGradient, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: Welcome.haloRadius, options: []
            )
            context.restoreGState()
        }
        context.rotate(by: CGFloat(star.rotation) * .pi / 180)
        context.scaleBy(x: CGFloat(star.scale), y: CGFloat(star.scale))
        context.addPath(starShape)
        context.setFillColor(white)
        context.fillPath()
        context.restoreGState()
    }

    private static func stroke(_ path: CGPath, width: CGFloat, in context: CGContext) {
        context.addPath(path)
        context.setLineWidth(width)
        context.strokePath()
    }

    // MARK: - Built once

    // Core Graphics paths and gradients are immutable once made, so sharing
    // them between threads is safe even though CoreGraphics doesn't mark
    // them Sendable.
    private static let white = CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)
    private static let tileColor = Welcome.tileColor.cgColor()
    private nonisolated(unsafe) static let globe = Geometry.circle(radius: Geometry.globeRadius)
    private nonisolated(unsafe) static let meridianClip = Geometry.circle(radius: Geometry.meridianClipRadius)
    private nonisolated(unsafe) static let bandFront = Geometry.half(.front, of: Geometry.band)
    private nonisolated(unsafe) static let bandBack = Geometry.half(.back, of: Geometry.band)
    private nonisolated(unsafe) static let restingOrbitFront = Geometry.half(.front, of: Geometry.thinOrbit)
    private nonisolated(unsafe) static let restingOrbitBack = Geometry.half(.back, of: Geometry.thinOrbit)
    /// Centred on the origin: `drawStar` moves it to `starCenter`.
    private nonisolated(unsafe) static let starShape = Geometry.starPath
    private nonisolated(unsafe) static let tileShape = CGPath(
        roundedRect: CGRect(
            x: -Welcome.tileSize.width / 2, y: -Welcome.tileSize.height / 2,
            width: Welcome.tileSize.width, height: Welcome.tileSize.height
        ),
        cornerWidth: Welcome.tileCornerRadius, cornerHeight: Welcome.tileCornerRadius, transform: nil
    )
    private nonisolated(unsafe) static let shineGradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [white.copy(alpha: Geometry.shineOpacity) ?? white, white.copy(alpha: 0) ?? white] as CFArray,
        locations: [0, 1]
    )
    private nonisolated(unsafe) static let haloGradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: Welcome.haloStops.map { white.copy(alpha: $0.opacity) ?? white } as CFArray,
        locations: Welcome.haloStops.map(\.location)
    )
}
