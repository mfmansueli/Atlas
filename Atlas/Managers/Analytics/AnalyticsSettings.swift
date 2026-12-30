//
//  AnalyticsSettings.swift
//  Atlas
//

import Foundation

/// Analytics' settings and what it remembers per app, as one file.
struct AnalyticsSettings: Hashable, Sendable, Codable {
    /// The team's vendor number, for Sales and Trends; "" until typed in.
    var vendorNumber = ""
    var refreshMode = AnalyticsRefreshMode.everyMorning
    /// A sales read was refused: the key's role can't read Sales and Trends.
    var keyCannotReadSales = false
    var records: [String: AnalyticsAppRecord] = [:]
    var findings: [String: AnalyticsFindingsState] = [:]
    /// "Is this you?" answers per app (board 96). Optional so a file saved
    /// before it reads.
    var traffic: [String: TrafficChoices]?
    /// When Sales and Trends was last read, for `AnalyticsStore.isSalesDue`.
    var salesLastRead: Date?
    /// When the days the last read didn't get to are asked for again; nil
    /// when it got to them all.
    var salesReadAgainAt: Date?
}
