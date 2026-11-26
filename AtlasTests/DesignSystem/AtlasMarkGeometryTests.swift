//
//  AtlasMarkGeometryTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The icon board's geometry (26 Nov): one source for every drawing.
@Suite("Atlas mark geometry")
struct AtlasMarkGeometryTests {
    @Test func theBandsFrontHalfRunsUnderTheCentre() {
        let box = AtlasMarkGeometry.half(.front, of: AtlasMarkGeometry.band).boundingBoxOfPath
        let back = AtlasMarkGeometry.half(.back, of: AtlasMarkGeometry.band).boundingBoxOfPath
        // y points down: the front half reaches lower than the back half.
        #expect(box.maxY > back.maxY)
        #expect(back.minY < box.minY)
    }

    @Test func theFrontHalfStartsAtTheLeftEndAndEndsAtTheRight() {
        let path = AtlasMarkGeometry.half(.front, of: GlobeBand(rx: 440, ry: 130, rotation: 0))
        var points: [CGPoint] = []
        path.applyWithBlock { element in
            let count = element.pointee.type == .addCurveToPoint ? 3 : element.pointee.type == .addQuadCurveToPoint ? 2 : 1
            if element.pointee.type != .closeSubpath {
                points.append(element.pointee.points[count - 1])
            }
        }
        #expect(abs((points.first?.x ?? 0) + 440) < 0.01)
        #expect(abs((points.last?.x ?? 0) - 440) < 0.01)
        #expect(points.contains { $0.y > 129 }, "Passes y 130, below the centre")
    }

    @Test func theStarIs96AcrossAtItsPlace() {
        let box = AtlasMarkGeometry.star().boundingBoxOfPath
        #expect(abs(box.width - 96) < 0.5)
        #expect(abs(box.midX - 310) < 0.5)
        #expect(abs(box.midY + 320) < 0.5)
        let bigger = AtlasMarkGeometry.star(scale: AtlasMarkGeometry.MenuBar.starScale).boundingBoxOfPath
        #expect(abs(bigger.width - 96 * 1.55) < 0.5)
    }

    @Test func theBackgroundsAreTheBoardsBlues() {
        let light = AtlasMarkGeometry.backgroundLight
        #expect(Int((light.top.red * 255).rounded()) == 0x1F)
        #expect(Int((light.bottom.blue * 255).rounded()) == 0xF2)
        let dark = AtlasMarkGeometry.backgroundDark
        #expect(Int((dark.top.green * 255).rounded()) == 0x90)
        #expect(Int((dark.bottom.blue * 255).rounded()) == 0xB8)
    }

    @Test func theMeridianTurnsWithItsWidth() {
        // Turned −14°, the 128 × 300 ellipse is about 586 tall and 288
        // wide; a wider one reaches further sideways.
        let icon = AtlasMarkGeometry.meridian().boundingBoxOfPath
        #expect(abs(icon.height - 586) < 4)
        #expect(abs(icon.width - 288) < 4)
        #expect(AtlasMarkGeometry.meridian(rx: 300).boundingBoxOfPath.width > icon.width)
    }
}
