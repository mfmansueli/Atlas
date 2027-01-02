//
//  TemplateShotImage.swift
//  Atlas
//

import SwiftUI

/// A landscape screenshot as wide as its place, a grey tile until it's
/// rendered.
struct TemplateShotImage: View {
    let queue: ScreenshotRenderQueue
    /// Nil while the set is read.
    let shot: TemplateShot?
    /// Rendered this wide, whatever the window's size.
    var pixelWidth = 640
    var cornerRadius: CGFloat = Metrics.templateShotRadius
    /// Width ÷ height before there's a shot.
    var aspect: CGFloat = 1.6
    @State private var image: CGImage?

    var body: some View {
        Color.clear
            .aspectRatio(shot?.aspect ?? aspect, contentMode: .fit)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .interpolation(.high)
                } else {
                    ImageLoadingTile(systemImage: nil, controlSize: .mini)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .environment(\.layoutDirection, .leftToRight)
            .task(id: shot?.id) { await load() }
            .accessibilityHidden(true)
    }

    private func load() async {
        guard let shot else { return }
        let loaded = shot.isExample
            ? TemplateExample.image(of: shot.job, pixelWidth: pixelWidth)
            : await queue.largeImage(for: shot.job, pixelWidth: pixelWidth)
        if !Task.isCancelled { image = loaded }
    }
}
