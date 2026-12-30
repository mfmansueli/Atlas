//
//  PriceTestPush.swift
//  Atlas
//

import Foundation

/// What a finished push does to the test its item belongs to: its start
/// makes it run from the day Apple starts the test price, the old prices
/// set the day they're back, its end ends it with no result. The prices
/// Apple scheduled are kept with their countries, so ending the test can
/// take them away.
enum PriceTestPush {
    static func applied(_ change: PendingChange, kind: PriceTestChanges.Kind, to test: PriceTest, on date: Date) -> PriceTest {
        var test = test
        let isUndo = change.source == .restore
        let day = startDay(of: change) ?? Calendar.gmtGregorian.startOfDay(for: date)
        switch kind {
        case .start where isUndo, .end:
            guard test.state == .running else { return test }
            test.state = .endedEarly
            test.endedOn = date
        case .start:
            guard test.state == .queued else { return test }
            test.state = .running
            test.startedOn = day
            test.wayBack = .waiting
            keep(change, in: &test)
        case .comeBack:
            guard test.state == .running else { return test }
            // Taken back from Activity: the test price stays again.
            test.wayBack = isUndo ? .offered(day: date) : .scheduled(day: day)
            keep(change, in: &test)
        }
        return test
    }

    /// The last of the days its prices start; nil without any, when they
    /// start with the push.
    private static func startDay(of change: PendingChange) -> Date? {
        change.requests.compactMap(SubscriptionPriceCreateRequest.init).compactMap(\.startDay).compactMap(AnalyticsDay.init(iso:)).max()?.date
    }

    /// A push leaves the undo of what it scheduled on the change
    /// (`SubscriptionPriceOutcome`): the price to take away.
    private static func keep(_ change: PendingChange, in test: inout PriceTest) {
        let made = change.restoreRequests.compactMap(ScheduledPriceRemoval.init).map(\.price)
        for index in test.countries.indices {
            test.countries[index].scheduled = made.first { $0.territoryID == test.countries[index].territoryID }
        }
    }
}
