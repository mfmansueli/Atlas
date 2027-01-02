//
//  TemplateShotBuilder.swift
//  Atlas
//

import Foundation

/// Lays out a template's first screenshots on a landscape screen with the
/// app's own captures and captions. Before there are captures, the drawn
/// example's windows stand in, and each shot says so.
struct TemplateShotBuilder {
    let document: ScreenshotsDocument
    let display: ScreenshotDisplayType
    let primary: StoreLocale
    let engine: ScreenshotLayoutEngine
    let sampleCaptions: [ScreenshotCaption]

    /// What a card shows: one large and two small beside it.
    static let cardCount = 3

    /// The language whose captures are shown: the primary one's, or
    /// another's when that one has none.
    private var captureLocale: String {
        let locales = document.captures.localesWithOwnInterface(displayType: display)
        return locales.contains(primary.code) ? primary.code : locales.first ?? primary.code
    }

    /// The screens with a capture, in the set's order.
    private var captures: [ScreenshotCapture] {
        let locale = captureLocale
        return document.captures.captures
            .filter { $0.displayType == display && $0.locale == locale && $0.isCompanion != true }
            .sorted { $0.slot < $1.slot }
    }

    /// The first `count` screenshots of `template`. With fewer captures
    /// than that, they take turns.
    func shots(_ template: ScreenshotTemplate, count: Int = cardCount) -> [TemplateShot] {
        let captures = captures
        return (0..<count).map { shot(template, at: $0, captures: captures) }
    }

    /// The screenshot every look is shown with, always the same one: the
    /// second, as most of a set looks, or the only one there is.
    func lookShot(_ template: ScreenshotTemplate) -> TemplateShot {
        let captures = captures
        return shot(template, at: captures.count == 1 ? 0 : 1, captures: captures)
    }

    private func shot(_ template: ScreenshotTemplate, at index: Int, captures: [ScreenshotCapture]) -> TemplateShot {
        let isExample = captures.isEmpty
        let capture = isExample ? TemplateExample.capture(on: display, slot: index) : captures[index % captures.count]
        let captionSlot = isExample ? index : document.captionSlot(capture.slot, on: display)
        let caption = captionSlot.flatMap { document.captions.caption(locale: primary.code, slot: $0) } ?? sampleCaptions[index % sampleCaptions.count]
        let slot = min(index, max(0, template.slots.count - 1))
        let layout = engine.layout(template, slot: slot, locale: primary, displayType: display, caption: caption, captureSize: capture.pixelSize)
        let key = RenderKey(
            templateHash: template.contentHash, locale: primary.code, displayType: display, slot: slot, caption: caption,
            captureID: isExample ? "example|\(capture.id)" : capture.id, store: layout.storeSignature
        )
        return TemplateShot(job: RenderJob(key: key, layout: layout, capture: capture), headline: caption.headline, isExample: isExample)
    }
}
