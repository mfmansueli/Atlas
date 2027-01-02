//
//  DeviceCaptureThumbnail.swift
//  Atlas
//

import SwiftUI

/// A chosen capture's picture, decoded small; a grey tile until then, and
/// for a file that isn't an image.
struct DeviceCaptureThumbnail: View {
    let file: ScreenshotHandChosenFile
    let size: CGSize
    var cornerRadius = Radius.menuRow

    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            Palette.fill2
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Palette.separator2, lineWidth: 0.5) }
        .task(id: file.id) {
            // Filled from the shorter side, so a capture of another shape
            // stays sharp.
            image = await DeviceCaptureImage.decode(file.data, maxPixel: Int(max(size.width, size.height) * displayScale * 2))
        }
        .accessibilityHidden(true)
    }

    /// A file's picture in the sheets.
    static func rowSize(on device: DeviceSpec.Device) -> CGSize {
        switch ScreenshotDeviceThumbnail.style(for: device) {
        case .watch: CGSize(width: Metrics.captureFileWidthWatch, height: Metrics.captureFileHeightWatch)
        case .phone, .window: CGSize(width: Metrics.captureFileWidthVision, height: Metrics.captureFileHeightVision)
        }
    }
}
