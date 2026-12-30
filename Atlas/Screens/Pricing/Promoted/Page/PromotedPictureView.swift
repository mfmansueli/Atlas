//
//  PromotedPictureView.swift
//  Atlas
//

import SwiftUI

/// A purchase's picture as the App Store cuts it: the waiting file's, or
/// Apple's while it downloads. The file itself is always the full square.
struct PromotedPictureView: View {
    let source: PromotedPictureSource
    var size = Metrics.promotedPictureSize
    var radius = Metrics.promotedPictureRadius
    /// Drawn when there's no picture yet: the app's icon in the App Store
    /// preview, a photo symbol everywhere else.
    var app: StoreApp?

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Group {
            if let url = source.url {
                CachedRemoteImage(url: url, maxPixelSize: PromotedPictureSource.pixels) { phase in
                    if let image = phase.image {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ImageLoadingTile(isLoading: phase.isLoading, controlSize: size > Metrics.promotedPictureSize ? .small : .mini)
                    }
                }
            } else if let app {
                AppIconTile(name: app.name, icon: app.icon, size: size)
            } else {
                ImageLoadingTile(isLoading: false)
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(contrast == .increased ? Palette.separator2 : Palette.separator, lineWidth: contrast == .increased ? 1 : 0.5)
        }
        .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}
