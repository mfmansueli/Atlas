//
//  DeviceCaptureResultPicture.swift
//  Atlas
//

import SwiftUI

/// A screenshot Atlas makes of a chosen capture, drawn from the file's own
/// bytes: in its window under the caption, or the capture as it is while it
/// has no caption.
struct DeviceCaptureResultPicture: View {
    let item: DeviceCaptureDraft.Item
    let preview: SlotPreview?
    let size: CGSize

    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.menuRow, style: .continuous)
        ZStack {
            Palette.fill2
            if let image {
                if let preview {
                    SlotPreviewImage(preview: preview, capture: image, width: size.width)
                } else {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFill()
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Palette.separator2, lineWidth: 0.5) }
        .task(id: item.id) {
            image = await DeviceCaptureImage.decode(item.file.data, maxPixel: Int(size.width * displayScale))
        }
        .accessibilityHidden(true)
    }
}
