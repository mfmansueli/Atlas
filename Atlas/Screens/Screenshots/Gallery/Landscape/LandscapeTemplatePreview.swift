//
//  LandscapeTemplatePreview.swift
//  Atlas
//

import SwiftUI

/// A landscape card's picture: one large screenshot and two small beside
/// it, in the app's own windows.
struct LandscapeTemplatePreview: View {
    let queue: ScreenshotRenderQueue
    /// Empty while the set is read.
    let shots: [TemplateShot]
    /// Width ÷ height of one screenshot.
    let aspect: CGFloat
    let isInUse: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.templateCardRadius, style: .continuous)
        Color.clear
            .aspectRatio(aspect * 1.5, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    let large = Self.largeWidth(in: proxy.size.width, aspect: aspect)
                    HStack(alignment: .top, spacing: Metrics.templateShotGap) {
                        TemplateShotImage(queue: queue, shot: shot(0), pixelWidth: 720, aspect: aspect)
                            .frame(width: large)
                        VStack(spacing: Metrics.templateShotGap) {
                            TemplateShotImage(queue: queue, shot: shot(1), pixelWidth: 360, aspect: aspect)
                            TemplateShotImage(queue: queue, shot: shot(2), pixelWidth: 360, aspect: aspect)
                        }
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
            .padding(Metrics.templateCardPadding)
            .background(Palette.fill1, in: shape)
            .overlay { shape.strokeBorder(isInUse ? Palette.accent : Palette.separator, lineWidth: isInUse ? 2 : 0.5) }
    }

    private func shot(_ index: Int) -> TemplateShot? {
        shots.indices.contains(index) ? shots[index] : nil
    }

    /// The large one's width, so the two small ones end where it does:
    /// w = a·h for the large, a·(h − gap) ÷ 2 for the small.
    static func largeWidth(in width: CGFloat, aspect: CGFloat) -> CGFloat {
        let gap = Metrics.templateShotGap
        return max(0, (width - gap * (1 - aspect / 2)) / 1.5)
    }
}
