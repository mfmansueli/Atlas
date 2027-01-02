//
//  AppleReviewSummaryFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Apple's made-up summaries of the Reviews tests' app.
enum AppleReviewSummaryFixtures {
    static func summary(
        _ territory: String, language: String = "en", platform: String = "IOS", text: String? = nil, daysAgo: Double = 2, translation: String? = nil,
        id: String? = nil
    ) -> AppleReviewSummary {
        AppleReviewSummary(
            id: id ?? "s-\(territory)", territory: territory, platform: platform, locale: language, languageCode: language,
            text: text ?? "Summary \(territory)", date: ReviewsTestData.now.addingTimeInterval(-daysAgo * 86400), translation: translation
        )
    }

    static let all = [summary("US"), summary("DE", language: "de"), summary("JP", language: "ja"), summary("IT", language: "it")]
}
