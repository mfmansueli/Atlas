//
//  ScreenshotsViewModel+LandscapeTemplates.swift
//  Atlas
//

import Foundation

/// Templates on a landscape screen (README-DS §34): a Mac or Apple Vision
/// Pro app's gallery, and the looks Make Screenshots offers it.
extension ScreenshotsViewModel {
    /// The landscape screen the app's templates are shown on; nil for an
    /// iPhone, iPad or Apple Watch app.
    var landscapeDisplay: ScreenshotDisplayType? {
        switch context.family {
        case .mac: .mac
        case .vision: .visionPro
        case .iOS, .watch: nil
        }
    }

    /// `starter`'s first screenshots, one large and two small on its card;
    /// empty until the set is read.
    func templateShots(_ starter: TemplateStarter, on display: ScreenshotDisplayType) -> [TemplateShot] {
        shotBuilder(on: display)?.shots(starterTemplate(starter)) ?? []
    }

    /// The screenshot every look is shown with, in `starter` (its simple
    /// colors from `palette`, as a run makes it) or, for nil, in the
    /// template the set has.
    func lookShot(_ starter: TemplateStarter?, on display: ScreenshotDisplayType, palette: IconPalette?) -> TemplateShot? {
        guard let builder = shotBuilder(on: display) else { return nil }
        guard let starter else { return document?.template.map(builder.lookShot) }
        var template = starterTemplate(starter)
        if let palette { StarterDirectionMaker.color(&template, as: starter, with: palette) }
        return builder.lookShot(template)
    }

    /// "12 templates", on `display` and of `style`.
    func landscapeCount(on display: ScreenshotDisplayType, in style: TemplateStarter.Style? = nil) -> String {
        let count = TemplateStarter.starters(in: style, on: display).count
        return count == 1
            ? String(localized: "1 template", comment: "kind:label · how many screenshot templates")
            : String(localized: "\(count) templates", comment: "kind:label · how many screenshot templates")
    }

    private func starterTemplate(_ starter: TemplateStarter) -> ScreenshotTemplate {
        ScreenshotTemplate.starter(
            starter, id: app.id, title: app.name, slotCount: max(document?.slotCount ?? 0, TemplateShotBuilder.cardCount)
        )
    }

    private func shotBuilder(on display: ScreenshotDisplayType) -> TemplateShotBuilder? {
        document.map {
            TemplateShotBuilder(
                document: $0, display: display, primary: context.primaryLocale, engine: layoutEngine, sampleCaptions: Self.sampleCaptions
            )
        }
    }
}
