//
//  AtlasMarkTileTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The small app icon beside Atlas's notes (board 46): the white glyph,
/// 26 pt, on a 34 pt tile of the icon's blue.
@Suite("Atlas mark tile")
struct AtlasMarkTileTests {
    typealias Geometry = AtlasMarkGeometry
    typealias Sizes = AtlasMarkGeometry.AppIcon

    /// Everything the glyph draws, stroked, in icon units.
    private static var glyphBounds: CGRect {
        let strokes: [(CGPath, CGFloat)] = [
            (Geometry.half(.front, of: Geometry.band), Geometry.bandWidth),
            (Geometry.half(.back, of: Geometry.band), Geometry.bandWidth),
            (Geometry.half(.front, of: Geometry.thinOrbit), Geometry.thinOrbitWidth),
            (Geometry.half(.back, of: Geometry.thinOrbit), Geometry.thinOrbitWidth),
            (Geometry.circle(radius: Geometry.globeRadius), Geometry.rimWidth),
        ]
        return strokes
            .map { $0.0.copy(strokingWithWidth: $0.1, lineCap: .round, lineJoin: .round, miterLimit: 10).boundingBoxOfPath }
            .reduce(Geometry.star().boundingBoxOfPath) { $0.union($1) }
    }

    @Test func theTileIsTheBoardsSize() {
        #expect(Sizes.noteTileSide == 34)
        #expect(Sizes.noteGlyphSide == 26)
        #expect(Sizes.noteTileCornerRadius == 9)
    }

    @Test func theGlyphFitsInsideTheTileWithRoomAround() {
        let scale = Sizes.noteGlyphSide / Geometry.canvas
        let glyph = Self.glyphBounds
        let tile = CGRect(x: -Sizes.noteTileSide / 2, y: -Sizes.noteTileSide / 2, width: Sizes.noteTileSide, height: Sizes.noteTileSide)
        let drawn = glyph.applying(CGAffineTransform(scaleX: scale, y: scale))
        #expect(tile.insetBy(dx: Sizes.noteTileCornerRadius / 2, dy: Sizes.noteTileCornerRadius / 2).contains(drawn), "\(drawn)")
        // The glyph stays inside the icon's own square, so the tile shows
        // all of it, the star included.
        #expect(Geometry.square.contains(glyph))
    }

    @Test func thePreviewSidesAreTheSpecs() {
        #expect(Sizes.previewSides == [26, 64, 256, 1024])
    }
}
