//
//  WelcomeMarkDrawingTests.swift
//  AtlasTests
//

import CoreGraphics
import Testing
@testable import Atlas

/// The welcome header's mark at rest is the app icon, pixel for pixel.
@Suite("WelcomeMarkDrawing")
struct WelcomeMarkDrawingTests {
    private static let side = 256

    @Test func theStillMarkIsTheIcon() throws {
        let icon = try Self.render { context in
            AtlasIconDrawing.drawInIconSpace(context, background: false)
        }
        let still = try Self.render { context in
            WelcomeMarkDrawing.draw(WelcomeMotion(time: 12.5, isStill: true), in: context)
        }
        #expect(Self.largestDifference(icon, still) <= 2)
    }

    @Test func theMovingMarkLeavesTheIcon() throws {
        let icon = try Self.render { context in
            AtlasIconDrawing.drawInIconSpace(context, background: false)
        }
        let glinting = try Self.render { context in
            WelcomeMarkDrawing.draw(WelcomeMotion(time: 2.4), in: context)
        }
        #expect(Self.largestDifference(icon, glinting) > 40)
    }

    /// RGBA bytes of a transparent square with `draw` in icon space.
    private static func render(_ draw: (CGContext) -> Void) throws -> [UInt8] {
        let context = try #require(CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let scale = CGFloat(side) / AtlasMarkGeometry.canvas
        context.translateBy(x: CGFloat(side) / 2, y: CGFloat(side) / 2)
        context.scaleBy(x: scale, y: -scale)
        draw(context)
        let data = try #require(context.data)
        return Array(UnsafeBufferPointer(start: data.assumingMemoryBound(to: UInt8.self), count: side * side * 4))
    }

    private static func largestDifference(_ first: [UInt8], _ second: [UInt8]) -> Int {
        zip(first, second).reduce(0) { max($0, abs(Int($1.0) - Int($1.1))) }
    }
}
