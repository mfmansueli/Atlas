//
//  PageTestVersionAtApple.swift
//  Atlas
//

import Foundation

/// A version of a test as App Store Connect has it: its icon, and what its
/// page shows in the app's first language.
struct PageTestVersionAtApple: Codable, Hashable, Sendable, Identifiable {
    var treatment: ProductPageTreatment
    var languages: [ProductPageTreatmentLocalization] = []
    var screenshotSets: [LiveScreenshotSet] = []
    var previewSets: [LiveAppPreviewSet] = []

    var id: String { treatment.id }

    /// How many screenshots its page has in the first language.
    var screenshotCount: Int { screenshotSets.reduce(0) { $0 + $1.screenshots.count } }
    var previewCount: Int { previewSets.reduce(0) { $0 + $1.previewCount } }

    var news: PageTestNews {
        PageTestNews(
            icon: treatment.iconName != nil, screenshots: screenshotCount > 0, appPreviews: previewCount > 0,
            artwork: languages.contains { !$0.placements.isEmpty }
        )
    }

    /// The screenshots the card draws: iPhone's, else the first set's.
    var shots: [LiveScreenshot] {
        (screenshotSets.first { $0.displayType == .iPhone } ?? screenshotSets.first { !$0.screenshots.isEmpty })?.screenshots ?? []
    }
}
