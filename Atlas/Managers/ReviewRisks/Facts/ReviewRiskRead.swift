//
//  ReviewRiskRead.swift
//  Atlas
//

import Foundation

/// What one check read: the app in App Store Connect, its links, its live
/// screenshots, its project and the person's other apps. Nothing in it
/// depends on what waits on this Mac, so it's kept while Atlas is open and
/// a change in Review & Push is checked again without asking Apple
/// (`ReviewRiskFactsLoader.facts(for:from:)`).
struct ReviewRiskRead: Sendable {
    var shared: ReviewRiskSharedContent
    /// When it started: what's pushed after it isn't in here.
    var readAt: Date
    /// The In-App Events' texts, the product pages' and the captions.
    var otherTexts: [ReviewRiskText] = []
    var siblings: [ReviewRiskSiblingApp]?
    var products: ReviewRiskProductFacts?
    /// The pushed links, and whether they open.
    var links: ReviewRiskLinkFacts?
    var project: ReviewRiskProjectFacts?
    var screenshots: ReviewRiskScreenshotFacts?

    /// The store page was read: without it most checks can't say anything.
    var hasStorePage: Bool { shared.storePage != nil }
}
