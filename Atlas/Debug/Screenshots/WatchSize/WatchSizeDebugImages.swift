//
//  WatchSizeDebugImages.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation

/// The Apple Watch screenshots of the size scenes: LumenWatch's four screens
/// and a check, drawn at the size a set takes.
@MainActor
enum WatchSizeDebugImages {
    private static let renderer = MockLumenCaptureRenderer()

    /// Screenshot `slot` (from 0) of a language, as a PNG without
    /// transparency.
    static func png(locale: String, slot: Int, size: PixelSize) -> Data {
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil, width: size.width, height: size.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return Data() }
        let canvas = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        if slot < MockLumenWatchKind.allCases.count {
            let capture = ScreenshotsSampleData.capture(locale: locale, display: .watch, slot: slot)
            if let screen = renderer.image(for: capture, pixelWidth: size.width) { context.draw(screen, in: canvas) }
        } else {
            drawCheck(in: context, canvas: canvas)
        }
        return context.makeImage().flatMap(ScreenshotPNG.data) ?? Data()
    }

    private static func drawCheck(in context: CGContext, canvas: CGRect) {
        context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
        context.fill(canvas)
        let side = canvas.width * 0.5
        let circle = CGRect(x: canvas.midX - side / 2, y: canvas.midY - side / 2, width: side, height: side)
        context.setFillColor(red: 0.62, green: 0.6, blue: 1, alpha: 1)
        context.fillEllipse(in: circle)
        context.setStrokeColor(red: 0, green: 0, blue: 0, alpha: 1)
        context.setLineWidth(side * 0.1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addLines(between: [
            CGPoint(x: circle.minX + side * 0.28, y: circle.minY + side * 0.5),
            CGPoint(x: circle.minX + side * 0.44, y: circle.minY + side * 0.33),
            CGPoint(x: circle.minX + side * 0.72, y: circle.minY + side * 0.66),
        ])
        context.strokePath()
    }
}
#endif
