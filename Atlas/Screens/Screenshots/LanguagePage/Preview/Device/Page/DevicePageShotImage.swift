//
//  DevicePageShotImage.swift
//  Atlas
//

import SwiftUI

/// A screenshot on the page Preview draws, or a tile while its image
/// loads, with the accent's edge when it isn't pushed yet.
struct DevicePageShotImage: View {
    let image: CGImage?
    var isLoading = true
    let size: CGSize
    let radius: CGFloat
    var isNew = false
    /// The edge of a new one: the accent, or the watch page's own blue.
    var edge = Palette.accent
    var edgeWidth = Metrics.devicePreviewNewEdge

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
            } else {
                ImageLoadingTile(isLoading: isLoading, systemImage: nil)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(isNew ? edge : Palette.separator2, lineWidth: isNew ? edgeWidth : Metrics.devicePreviewHairline)
        }
    }
}
