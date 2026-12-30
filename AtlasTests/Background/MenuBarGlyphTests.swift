//
//  MenuBarGlyphTests.swift
//  AtlasTests
//

import AppKit
import Testing
@testable import Atlas

@MainActor
@Suite("MenuBarGlyph and GlobeBand")
struct MenuBarGlyphTests {
    private static let states: [MenuBarIconState] = [.idle, .working, .needsYou, .paused, .cantConnect]

    @Test func imagesAreTemplatesAtMenuBarSizeDrawnAt2x() throws {
        for state in Self.states {
            let image = MenuBarGlyph.image(for: state)
            #expect(image.isTemplate)
            #expect(image.size == NSSize(width: 18, height: 18))
            #expect(image.accessibilityDescription == state.accessibilityLabel)
            let rep = try #require(image.representations.first as? NSBitmapImageRep)
            #expect(rep.pixelsWide == 36)
            #expect(rep.pixelsHigh == 36)
        }
    }

    @Test func everyStateDrawsSomethingDifferent() {
        let pictures = Self.states.map { MenuBarGlyph.image(for: $0).tiffRepresentation }
        #expect(pictures.allSatisfy { $0 != nil })
        #expect(Set(pictures.compactMap(\.self)).count == Self.states.count)
    }

    @Test func theLoopIs84FramesEachItsOwnPicture() {
        let images = MenuBarGlyph.loopImages()
        #expect(images.count == 84)
        let templates = images.allSatisfy(\.isTemplate)
        #expect(templates)
        // The stretch moves every frame; two neighbours are only alike while
        // the globe hides all of it, on the back half.
        let pictures = images.map(\.tiffRepresentation)
        let still = pictures.indices.filter { pictures[$0] == pictures[($0 + 1) % pictures.count] }
        #expect(still.count < MenuBarWorkingLoop.frameCount / 6)
        #expect(still.allSatisfy { MenuBarWorkingLoop.position(at: MenuBarWorkingLoop.time(ofFrame: $0)) > 50 })
    }

    @Test func theStillWorkingGlyphIsTheLoopAtTwoTenths() {
        let still = MenuBarGlyphFrame.still(.working)
        #expect(still.state == .working)
        #expect(still.stretch?.time == 0.2)
        #expect(still.glyphOpacity == 0.34)
        #expect(still.starScale == 1)
        #expect(MenuBarGlyph.image(for: still).tiffRepresentation == MenuBarGlyph.image(for: .working).tiffRepresentation)
    }

    @Test func steadyLoopFramesAreKnownSoTheyAreDrawnOnce() {
        for index in [0, 1, 41, 83] {
            #expect(MenuBarGlyphFrame.loop(frame: index).loopFrame == index)
        }
        // The still frame (t = 0.2) isn't on the 84-frame grid; the moves
        // aren't steady frames.
        #expect(MenuBarGlyphFrame.still(.working).loopFrame == nil)
        var entering = MenuBarGlyphFrame.loop(frame: 2)
        entering.stretch?.clip = .enteredOnly
        #expect(entering.loopFrame == nil)
        #expect(MenuBarGlyphFrame.still(.idle).loopFrame == nil)
    }

    @Test func theMenuBarUsesTheIconsBandAndOrbit() {
        #expect(AtlasMarkGeometry.band == GlobeBand(rx: 440, ry: 130, rotation: -24))
        #expect(AtlasMarkGeometry.thinOrbit == GlobeBand(rx: 380, ry: 82, rotation: 38))
    }

    @Test func halvesRunEndToEnd() {
        let band = GlobeBand(rx: 440, ry: 130, rotation: 0)
        // Front: left end, bottom (y down), right end.
        #expect(abs(band.theta(on: .front, atLength: 0) - .pi) < 1e-9)
        #expect(abs(band.theta(on: .front, atLength: 1)) < 1e-9)
        let middle = band.point(theta: band.theta(on: .front, atLength: 0.5))
        #expect(abs(middle.x) < 1)
        #expect(abs(middle.y - 130) < 1)
        // Back: right end, top, left end.
        let top = band.point(theta: band.theta(on: .back, atLength: 0.5))
        #expect(abs(top.y + 130) < 1)
    }

    @Test func equalLengthsAreEqualArcsNotEqualAngles() {
        let band = GlobeBand(rx: 440, ry: 130, rotation: 0)
        // A tenth of the way along is much less than a tenth of the angle
        // near the narrow end of a flat ellipse.
        let theta = band.theta(on: .front, atLength: 0.1)
        #expect(Double.pi - theta > 0.1 * .pi)
    }

    @Test func pathsAreTurnedByTheRotation() {
        let band = AtlasMarkGeometry.band
        let box = band.path(.front).boundingBoxOfPath
        // Turned −24°, the right end sits higher (smaller y) than the left.
        let right = band.turned(band.point(theta: 0))
        let left = band.turned(band.point(theta: .pi))
        #expect(right.y < left.y)
        #expect(box.minX < -380)
        #expect(box.maxX > 380)
    }
}
