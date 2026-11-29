//
//  TwoPathState.swift
//  Atlas
//

import Foundation

/// What the top of Analytics → Overview shows (board 95): the grey
/// skeleton while Apple's store-page reports are being read, "Too few to
/// show rates" for an app with a handful of downloads, or the two paths.
enum TwoPathState: Hashable, Sendable {
    case loading
    case tooFew(appName: String, downloads: Int)
    case ready(TwoPathReport)

    /// Nil when there's nothing to say: no store-page data and nothing on
    /// its way.
    static func make(report: TwoPathReport?, isLoading: Bool) -> TwoPathState? {
        guard let report else { return isLoading ? .loading : nil }
        if report.isTooFew { return .tooFew(appName: report.appName, downloads: report.downloads) }
        return .ready(report)
    }

    var report: TwoPathReport? {
        if case let .ready(report) = self { return report }
        return nil
    }

    /// "Alba has 3 downloads so far; rates show from about 20."
    static func tooFewText(appName: String, downloads: Int) -> String {
        let minimum = AnalyticsText.count(TwoPathReport.minimumDownloads)
        if downloads == 1 {
            return String(localized: "\(appName) has 1 download so far; rates show from about \(minimum).", comment: "kind:empty-text · Analytics two paths")
        }
        return String(
            localized: "\(appName) has \(AnalyticsText.count(downloads)) downloads so far; rates show from about \(minimum).",
            comment: "kind:empty-text · Analytics two paths"
        )
    }
}
