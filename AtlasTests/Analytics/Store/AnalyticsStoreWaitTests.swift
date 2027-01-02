//
//  AnalyticsStoreWaitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Downloads Apple's hourly limit cut short: what came is kept, and the
/// rest follows by itself once Apple takes requests again (README-DS §35).
@MainActor
@Suite("Analytics · waiting for Apple")
struct AnalyticsStoreWaitTests {
    private let failure = AppleErrorCopy(summary: "Some reports didn’t load.", details: nil)

    @Test func theRestOfTheReportsFollowsTheWait() async {
        let store = AnalyticsStore()
        let services = FakeAnalyticsServices()
        services.reports.failure = failure
        services.waitsLeft = 1
        services.onOutlast = { services.reports.failure = nil }
        await store.refresh("app", services: services)
        #expect(services.reportLooks == 2)
        #expect(store.reportsError == nil)
    }

    @Test func withoutAWaitItsForTheNextCheck() async {
        let store = AnalyticsStore()
        let services = FakeAnalyticsServices()
        services.reports.failure = failure
        await store.refresh("app", services: services)
        #expect(services.reportLooks == 1)
        #expect(store.reportsError == failure.text)
    }

    @Test func theDaysLeftFollowTheWait() async {
        let store = AnalyticsStore()
        store.setVendorNumber("93207042")
        let services = FakeAnalyticsServices()
        services.sales.isRateLimited = true
        services.waitsLeft = 1
        services.onOutlast = { services.sales.isRateLimited = false }
        await store.refreshSales(services: services)
        #expect(services.salesDays.count == 2)
        #expect(!store.isSalesDue)
    }
}
