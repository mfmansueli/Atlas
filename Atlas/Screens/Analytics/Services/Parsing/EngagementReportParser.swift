//
//  EngagementReportParser.swift
//  Atlas
//

import Foundation

/// Reads Apple's "App Store Discovery and Engagement" and "App Store
/// Downloads" files (Standard or Detailed) into engagement facts.
enum EngagementReportParser {
    /// Page types whose page views are product page views: the page in the
    /// App Store, and the sheet other apps show.
    private static let productPageTypes: Set<String> = ["product page", "store sheet"]

    /// Apple's page type for a screenshot or preview opened full screen.
    private static let mediaViewType = "media view"

    /// Impressions, product page views, Get taps (straight from the results
    /// and on the page) and media views, per day and dimension, with
    /// Apple's Unique Counts beside the first two.
    static func engagement(_ table: DelimitedTable, appID: String?) -> [EngagementFact] {
        var facts: [EngagementFact] = []
        for row in table.rows {
            guard let fact = base(table, row, appID: appID), let counted = counted(fact, table, row) else { continue }
            facts.append(counted)
        }
        return EngagementFact.merged(facts)
    }

    /// The row's counts on `fact`; nil for a row the funnel doesn't read
    /// (Share and Open taps, other pages' views).
    private static func counted(_ fact: EngagementFact, _ table: DelimitedTable, _ row: [String]) -> EngagementFact? {
        var fact = fact
        let count = table.int("Counts", in: row)
        let unique = table.int("Unique Counts", in: row)
        let pageType = table.value("Page Type", in: row).lowercased()
        switch table.value("Event", in: row).lowercased() {
        // An event's card isn't the app's result: Apple's page counts it apart.
        case "impression" where pageType == eventPageType:
            return nil
        case "impression":
            fact.impressions = count
            fact.uniqueImpressions = unique
        case _ where pageType == mediaViewType:
            fact.mediaViews = count
        case "page view" where productPageTypes.contains(pageType):
            fact.pageViews = count
            fact.uniquePageViews = unique
        case "tap" where isGet(table.value("Engagement Type", in: row)):
            switch getTapPlace(pageType) {
            case .some(true): fact.getTapsFromResults = count
            case .some(false): fact.getTapsOnPage = count
            case .none: return nil
            }
        default:
            return nil
        }
        return fact
    }

    /// "Get", and its pre-order form; Share and Open aren't downloads.
    private static func isGet(_ engagementType: String) -> Bool {
        engagementType.lowercased().hasPrefix("get")
    }

    /// true for a Get tap straight from the results ("No page"), false on
    /// the product page or the sheet; nil anywhere else.
    private static func getTapPlace(_ pageType: String) -> Bool? {
        if pageType == "no page" || pageType.isEmpty { return true }
        if productPageTypes.contains(pageType) { return false }
        return nil
    }

    /// First-time downloads (and those straight from the results, without
    /// the page) and redownloads; updates and restores aren't part of the
    /// funnel.
    static func downloads(_ table: DelimitedTable, appID: String?) -> [EngagementFact] {
        var facts: [EngagementFact] = []
        for row in table.rows {
            guard let fact = base(table, row, appID: appID) else { continue }
            var counted = fact
            let count = table.int("Counts", in: row)
            switch table.value("Download Type", in: row).lowercased() {
            case "first-time download":
                counted.downloads = count
                if table.value("Page Type", in: row).lowercased() == "no page" { counted.downloadsWithoutPage = count }
            case "redownload": counted.redownloads = count
            default: continue
            }
            facts.append(counted)
        }
        return EngagementFact.merged(facts)
    }

    // MARK: - In-App Events

    /// Apple's page type for an in-app event's page.
    private static let eventPageType = "in-app event"

    /// The rows about in-app event pages, which the funnel leaves out: page
    /// views, taps on Open, Get and Remind Me, and downloads from the page.
    static func inAppEvents(_ table: DelimitedTable, kind: EngagementReportKind, appID: String?) -> [InAppEventFact] {
        var facts: [InAppEventFact] = []
        for row in table.rows where table.value("Page Type", in: row).lowercased() == eventPageType {
            guard let base = base(table, row, appID: appID) else { continue }
            var fact = InAppEventFact(day: base.day, title: named(table.value("Page Title", in: row)) ?? "")
            let count = table.int("Counts", in: row)
            switch kind {
            case .engagement:
                switch table.value("Event", in: row).lowercased() {
                case "page view": fact.pageViews = count
                case "tap": countTap(table.value("Engagement Type", in: row), count, on: &fact)
                default: continue
                }
            case .downloads:
                switch table.value("Download Type", in: row).lowercased() {
                case "first-time download": fact.downloads = count
                case "redownload": fact.redownloads = count
                default: continue
                }
            }
            facts.append(fact)
        }
        return InAppEventFact.merged(facts)
    }

    private static func countTap(_ engagementType: String, _ count: Int, on fact: inout InAppEventFact) {
        switch engagementType.lowercased() {
        case "open": fact.opens = count
        case "iae reminder": fact.reminders = count
        case "iae reminder deactivated": fact.remindersOff = count
        case let type where type.hasPrefix("get"): fact.getTaps = count
        default: break
        }
    }

    /// The row's day and dimensions; nil for another app's row or a row
    /// without a date.
    private static func base(_ table: DelimitedTable, _ row: [String], appID: String?) -> EngagementFact? {
        if let appID, table.has("App Apple Identifier"), table.value("App Apple Identifier", in: row) != appID { return nil }
        guard let day = AnalyticsDay(iso: table.value("Date", in: row)) else { return nil }
        return EngagementFact(
            day: day,
            territory: ReportTerritory.alpha2(table.value("Territory", in: row)),
            source: sourceName(table.value("Source Type", in: row)),
            device: table.value("Device", in: row),
            page: pageName(table.value("Page Title", in: row)),
            referrer: named(table.value("Source Info", in: row)),
            campaign: named(table.value("Campaign", in: row))
        )
    }

    /// A Detailed column's value; nil when it's empty, absent (the Standard
    /// reports) or Apple's "null".
    static func named(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespaces)
        switch trimmed.lowercased() {
        case "", "null", "none", "unavailable": return nil
        default: return trimmed
        }
    }

    /// Apple's casing differs between reports ("App Store search", "App
    /// Store Search"): one spelling, so the two reports' rows meet.
    static func sourceName(_ value: String) -> String {
        switch value.lowercased() {
        case "app store search": "App Store Search"
        case "app store browse": "App Store Browse"
        case "app referrer": "App Referrer"
        case "web referrer": "Web Referrer"
        case "institutional purchase": "Institutional"
        case "app clip": "App Clip"
        case "", "unavailable", "null": "Unavailable"
        default: value
        }
    }

    /// "" for the Standard reports; the Detailed ones name the default
    /// page in lowercase or leave it null.
    static func pageName(_ value: String) -> String {
        switch value.lowercased() {
        case "": ""
        case "default product page": "Default product page"
        case "null", "no page": "No page"
        default: value
        }
    }
}
