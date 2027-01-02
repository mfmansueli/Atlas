//
//  SampleOpening.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// The Sample App as a person finds it the first time: kept in memory, with
/// pushes that end at once. Use it under `.sampleStage`, and close the stage
/// when the test is done.
enum SampleOpening {
    /// Days someone may open it on: the boards' own, both sides of a year's
    /// end, the middle of summer and a leap day.
    static let days = ["2026-11-16", "2026-12-15", "2026-12-31", "2027-01-01", "2027-07-15", "2028-02-29"]
        .compactMap { AnalyticsDay(iso: $0)?.date.addingTimeInterval(12 * 3600) }

    /// Jan 1, 2027: its numbers and events are on both sides of a year's end.
    static let newYear = days[3]

    @MainActor
    static func workspace(on day: Date = newYear) -> SampleWorkspace {
        SampleWorkspace(folder: SampleFolder(root: nil), day: day, pushDelay: .zero)
    }
}
