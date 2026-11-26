//
//  ScreenshotsTopModel.swift
//  Atlas
//

import Foundation

/// What the top of Screenshots says (board 93A, README-DS §17), from the
/// language bar's counts: "10 suggestions · about 5 min" in blue, Accept n
/// in English (one language open with suggestions in it) and Accept All
/// Languages with the total.
struct ScreenshotsTopModel: Equatable, Sendable {
    let bar: LanguageBarModel
    /// The strip's All Languages card is open.
    var showsAllLanguages = false

    var hereCount: Int { bar.hereCount }
    var totalCount: Int { bar.totalCount }
    /// The languages with captions suggested.
    var languageCount: Int { bar.withSuggestions.count }

    /// "Accept 2 in English", with one language open and suggestions in it.
    var showsAcceptHere: Bool { !showsAllLanguages && hereCount > 0 }
    var acceptHereTitle: String { bar.acceptHereTitle }

    /// "Accept All Languages", or "All Languages Reviewed" once nothing
    /// waits.
    var acceptAllTitle: String { bar.acceptAllTitle }
    /// Filled while there's something to accept (README-DS §4).
    var acceptAllIsPrimary: Bool { totalCount > 0 }
    var acceptAllAccessibilityText: String { bar.acceptAllAccessibilityText }

    /// More than one language at once is part of Pro.
    var acceptAllNeedsPro: Bool { languageCount > 1 }
    var paywall: PaywallContext { .acceptAllLanguages(suggestions: totalCount, languages: languageCount) }

    /// "Accepts right away" and Ask First under the top.
    var showsAcceptsRightAway: Bool { bar.showsAcceptsRightAway }

    /// The blue line under the sentence; nil with nothing to review.
    var estimateText: String? {
        totalCount > 0 ? AppInformationReviewEstimate.text(for: totalCount) : nil
    }

    var estimateAccessibilityText: String {
        AppInformationReviewEstimate.accessibilityText(for: totalCount)
    }

    static var sentence: String {
        String(
            localized: "Images people swipe through on the App Store, per language and device.",
            comment: "kind:caption · Screenshots' sentence at the top"
        )
    }
}
