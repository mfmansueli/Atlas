//
//  AnalyticsAppRecord.swift
//  Atlas
//

import Foundation

/// What this Mac remembers about one app's Analytics: when Apple was
/// asked, and when the reports were last checked.
struct AnalyticsAppRecord: Hashable, Sendable, Codable {
    /// When "Ask Apple for Reports" went through (or when a request Apple
    /// already had was first seen); nil while Analytics is off.
    var askedOn: Date?
    /// Asking was refused: the key isn't Admin.
    var keyCannotAsk = false
    var lastChecked: Date?
    /// Whether the person has been told the first reports arrived.
    var announcedArrival = false
    /// The report requests Atlas made for the app, the only ones Stop may
    /// remove without saying so. Empty when it reads a request made
    /// elsewhere; nil when Atlas asked before it kept them.
    var madeRequestIDs: [String]?
    /// Days are missing that Apple no longer has as daily files: another
    /// one-time snapshot is asked for at each check until Apple takes it.
    var wantsSnapshot: Bool?
    /// When Apple last took another snapshot for those days.
    var snapshotAskedOn: Date?
    /// The person stopped reading a request Atlas didn't make: it's still
    /// at Apple, and isn't read again until they ask.
    var stoppedReading: Bool?
}
