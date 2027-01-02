//
//  TemplateStarter+Landscape.swift
//  Atlas
//

import Foundation

// The gallery templates on a landscape screen (Mac and Apple Vision Pro,
// README-DS §34): which ones work there, and what they're called and do
// with a window instead of a phone. `title` stays the template's name in
// plans and history.
extension TemplateStarter {
    /// The templates of `style` (every style for nil) that work on
    /// `display`.
    static func starters(in style: Style? = nil, on display: ScreenshotDisplayType) -> [TemplateStarter] {
        starters(in: style).filter { $0.works(on: display) }
    }

    /// Whether the template still shows what it's about on `display`, from
    /// rendering all 14 there. On Mac, Social Proof has a hand made to hold
    /// a phone and a screenshot without the app, and Playful's rating lands
    /// on its white petals. Apple Vision Pro draws the caption over an
    /// upright window with no shapes or ratings, so only the templates made
    /// of type and background are left; Arcade's capitals shrink the window
    /// to a thumbnail.
    func works(on display: ScreenshotDisplayType) -> Bool {
        switch (display, self) {
        case (.mac, .playful), (.mac, .socialProof): false
        case (.visionPro, .above), (.visionPro, .panorama), (.visionPro, .boldStack), (.visionPro, .poster),
             (.visionPro, .spotlight), (.visionPro, .editorial), (.visionPro, .highlight): true
        case (.visionPro, _): false
        default: true
        }
    }

    /// The name on a landscape screen: a Mac app has a window, not a
    /// device.
    var windowTitle: String {
        switch self {
        case .above: String(localized: "Caption above window", comment: "kind:label · a screenshot template for Mac or Apple Vision Pro")
        case .band: String(localized: "Caption below", comment: "kind:label · a screenshot template for Mac")
        default: title
        }
    }

    /// The gallery card's line on a landscape screen.
    func windowSummary(on display: ScreenshotDisplayType) -> String {
        switch self {
        case .above:
            String(localized: "A headline over the whole window, on your colors.", comment: "kind:description · a screenshot template for Mac")
        case .band: String(localized: "The window first, then one line of text.", comment: "kind:description · a screenshot template for Mac")
        case .panorama:
            String(localized: "One background runs across every screenshot.", comment: "kind:description · a screenshot template for Mac")
        case .boldStack where display == .visionPro:
            String(localized: "Heavy type in two weights, over the window.", comment: "kind:description · a screenshot template for Apple Vision Pro")
        case .boldStack: String(localized: "Heavy type, and a window that leans in.", comment: "kind:description · a screenshot template for Mac")
        case .cinema:
            String(localized: "A quiet serif under the window, on a deep color.", comment: "kind:description · a screenshot template for Mac")
        case .sparkle: String(localized: "Friendly type on a bright gradient.", comment: "kind:description · a screenshot template for Mac")
        case .spotlight where display == .visionPro:
            String(localized: "A big serif over the window, on a bright glow.", comment: "kind:description · a screenshot template for Apple Vision Pro")
        case .spotlight:
            String(localized: "A big serif over a window that lies back.", comment: "kind:description · a screenshot template for Mac")
        case .swoosh: String(localized: "Two colors trade places, with a ribbon behind.", comment: "kind:description · a screenshot template for Mac")
        case .poster where display == .visionPro:
            String(localized: "Tall, narrow capitals on black and gray.", comment: "kind:description · a screenshot template for Apple Vision Pro")
        case .poster:
            String(localized: "Tall, narrow capitals with bold white shapes.", comment: "kind:description · a screenshot template for Mac")
        case .editorial:
            String(localized: "A light first line over a bold one.", comment: "kind:description · a screenshot template for Mac or Apple Vision Pro")
        case .highlight:
            String(localized: "Each line sits on its own tilted marker.", comment: "kind:description · a screenshot template for Mac or Apple Vision Pro")
        case .arcade: String(localized: "Huge capitals, hand-drawn marks and props.", comment: "kind:description · a screenshot template for Mac")
        case .playful, .socialProof: summary
        }
    }

    /// The few words under a look's name in Make Screenshots.
    func windowLook(on display: ScreenshotDisplayType) -> String {
        switch self {
        case .above: String(localized: "Headline over the window", comment: "kind:description · a screenshot look, a few words")
        case .band: String(localized: "One line under the window", comment: "kind:description · a screenshot look, a few words")
        case .panorama: String(localized: "One background for all", comment: "kind:description · a screenshot look, a few words")
        case .boldStack where display == .visionPro:
            String(localized: "Heavy type in two weights", comment: "kind:description · a screenshot look, a few words")
        case .boldStack: String(localized: "Heavy type, leaning window", comment: "kind:description · a screenshot look, a few words")
        case .cinema: String(localized: "Serif, on a deep color", comment: "kind:description · a screenshot look, a few words")
        case .sparkle: String(localized: "Friendly type, bright colors", comment: "kind:description · a screenshot look, a few words")
        case .spotlight: String(localized: "Big serif, bright glow", comment: "kind:description · a screenshot look, a few words")
        case .swoosh: String(localized: "Two colors and a ribbon", comment: "kind:description · a screenshot look, a few words")
        case .poster: String(localized: "Tall, narrow capitals", comment: "kind:description · a screenshot look, a few words")
        case .editorial: String(localized: "Light line over a bold one", comment: "kind:description · a screenshot look, a few words")
        case .highlight: String(localized: "Each line on a marker", comment: "kind:description · a screenshot look, a few words")
        case .arcade: String(localized: "Huge capitals and props", comment: "kind:description · a screenshot look, a few words")
        case .playful, .socialProof: title
        }
    }
}
