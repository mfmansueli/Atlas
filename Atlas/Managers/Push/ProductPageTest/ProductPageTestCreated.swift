//
//  ProductPageTestCreated.swift
//  Atlas
//

import Foundation

/// A test that's in App Store Connect: its IDs, the languages whose
/// variant is on the treatment, the ones that failed and why, and whether
/// it runs or waits for App Review.
struct ProductPageTestCreated: Hashable, Sendable {
    var experimentID: String
    var treatmentID: String
    var name: String
    var placement: ProductPageTestPlacement
    var treatmentName: String
    var placedLocales: [String]
    /// Language → why its variant isn't on the treatment.
    var failedLocales: [String: String] = [:]
    var isStarted = false
    /// It was asked to start, and Apple has to review it first: it joins
    /// what's ready in the Submit sheet.
    var needsReview = false
    /// Why it couldn't start, when it was asked to.
    var startFailure: String?

    /// "“Header: Interface vs Outcome” is a draft with the Outcome header in
    /// 12 languages. Submit it for review, then…"
    var summary: String {
        let languages = placedLocales.count == 1 ? String(localized: "1 language") : String(localized: "\(placedLocales.count) languages")
        let what = String(localized: "the \(treatmentName) \(placement.title.lowercased()) in \(languages)")
        var text = isStarted
            ? String(localized: "“\(name)” is running with \(what).", comment: "kind:description · a page test, its name, “the Outcome header in 12 languages”")
            : String(
                localized: "“\(name)” is a draft with \(what). Submit it for review, then start it in App Store Connect.",
                comment: "kind:description · a page test, its name, “the Outcome header in 12 languages”"
            )
        if let startFailure {
            text += " " + String(localized: "It couldn’t start (\(startFailure)).", comment: "kind:error · a page test, why Apple refused")
        }
        if !failedLocales.isEmpty {
            let missing = failedLocales.keys.sorted().formatted(.list(type: .and))
            text += " " + String(localized: "Not on the treatment: \(missing).")
        }
        return text
    }
}
