//
//  DeviceCaptureDebugFiles.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation

/// Captures for the Import Captures… scenes: LumenWatch's screens at an
/// Apple Watch size, and Lumen's window in a room as Apple Vision Pro
/// captures it. Opaque PNGs, as a simulator saves them.
@MainActor
enum DeviceCaptureDebugFiles {
    private static let renderer = MockLumenCaptureRenderer()

    static func watch(_ name: String, slot: Int, size: PixelSize = DeviceSpec.watch.mainSize) -> ScreenshotHandChosenFile {
        let capture = ScreenshotsSampleData.capture(locale: "en-US", display: .watch, slot: slot)
        return file(name, size: size) { context, bounds in
            guard let image = renderer.image(for: capture, pixelWidth: size.width) else { return }
            context.draw(image, in: bounds)
        }
    }

    static func vision(_ name: String, slot: Int, size: PixelSize = DeviceSpec.visionPro.mainSize) -> ScreenshotHandChosenFile {
        let capture = ScreenshotsSampleData.capture(
            locale: "en-US", display: .visionPro, slot: slot, pixelSize: SampleEveryDevice.visionCaptureSize
        )
        let rooms: [(top: [CGFloat], bottom: [CGFloat])] = [
            ([0.56, 0.78, 0.9, 1], [0.2, 0.42, 0.62, 1]), ([0.96, 0.7, 0.54, 1], [0.36, 0.2, 0.37, 1]),
            ([0.6, 0.78, 0.66, 1], [0.24, 0.43, 0.35, 1]), ([0.14, 0.21, 0.4, 1], [0.24, 0.32, 0.53, 1]),
        ]
        let room = rooms[slot % rooms.count]
        return file(name, size: size) { context, bounds in
            let space = context.colorSpace ?? CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorSpace: space, colorComponents: room.bottom + room.top, locations: [0, 1], count: 2) {
                context.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: bounds.height), options: [])
            }
            guard let image = renderer.image(for: capture, pixelWidth: size.width / 2) else { return }
            let height = bounds.height * 0.62
            let width = height * CGFloat(image.width) / CGFloat(max(1, image.height))
            context.draw(image, in: CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2, width: width, height: height))
        }
    }

    private static func file(_ name: String, size: PixelSize, draw: (CGContext, CGRect) -> Void) -> ScreenshotHandChosenFile {
        let space = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil, width: size.width, height: size.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return ScreenshotHandChosenFile(fileName: name, data: Data()) }
        draw(context, CGRect(x: 0, y: 0, width: size.width, height: size.height))
        return ScreenshotHandChosenFile(fileName: name, data: context.makeImage().flatMap(ScreenshotPNG.data) ?? Data())
    }
}
#endif
