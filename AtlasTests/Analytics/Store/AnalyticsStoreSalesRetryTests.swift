//
//  AnalyticsStoreSalesRetryTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Sales and Trends that failed: the days that loaded are kept, the rest
/// are named, and a Mac that never read a day asks again at launch.
@MainActor
@Suite("Analytics · Sales retry")
struct AnalyticsStoreSalesRetryTests {
    private func day(_ iso: String) throws -> AnalyticsDay {
        try #require(AnalyticsDay(iso: iso))
    }

    @Test func noFailedDayIsNoProblem() {
        #expect(AnalyticsStore.salesProblem(in: SalesDownload()) == nil)
    }

    @Test func oneFailedDayIsNamedInWords() throws {
        var download = SalesDownload()
        download.failedDays = try [day("2026-11-09")]
        let text = try #require(AnalyticsStore.salesProblem(in: download))
        #expect(text.hasPrefix("Sales for one day didn’t load."))
    }

    @Test func manyFailedDaysAreCountedWithApplesWordsInDetails() throws {
        var download = SalesDownload()
        download.failedDays = try ["2026-11-01", "2026-11-02", "2026-11-03"].map(day)
        download.failure = AppleErrorCopy(summary: "Sales didn’t load.", details: "PARAMETER_ERROR.INVALID — Invalid vendor number specified.")
        let text = try #require(AnalyticsStore.salesProblem(in: download))
        #expect(text.hasPrefix("Sales for 3 days didn’t load."))
        #expect(text.contains("Invalid vendor number specified."))
    }

    @Test func aVendorWithNoDayReadAsksAgainOncePerLaunch() async {
        let store = AnalyticsStore()
        #expect(!store.hasNeverReadSales)
        store.setVendorNumber("93207042")
        #expect(store.hasNeverReadSales)
        await store.refreshSales(services: FakeAnalyticsServices())
        #expect(!store.hasNeverReadSales)
    }

    // MARK: - Apple's hourly limit

    private final class Clock {
        var now = Date(timeIntervalSince1970: 1_800_000_000)
    }

    private func store(_ clock: Clock) -> AnalyticsStore {
        let store = AnalyticsStore()
        store.now = { clock.now }
        store.setVendorNumber("93207042")
        return store
    }

    /// The first read asks for months of days: what the limit left out goes
    /// on a little later, not the next day.
    @Test func theDaysLeftAtTheLimitAreReadLater() async {
        let clock = Clock()
        let store = store(clock)
        let services = FakeAnalyticsServices()
        services.sales.isRateLimited = true
        await store.refreshSales(services: services)
        #expect(!store.isSalesDue, "Not at once: the limit is still there")
        clock.now += AnalyticsStore.salesRetryDelay
        #expect(store.isSalesDue)

        services.sales.isRateLimited = false
        await store.refreshSales(services: services)
        #expect(!store.isSalesDue, "It has them all")
        clock.now += AnalyticsStore.salesRetryDelay
        #expect(!store.isSalesDue)
    }

    @Test func aFirstReadThatDidntArriveIsAskedForAgain() async {
        let clock = Clock()
        let store = store(clock)
        let services = FakeAnalyticsServices()
        services.salesError = AppStoreConnectError.rateLimited
        #expect(store.isSalesDue)
        await store.refreshSales(services: services)
        #expect(!store.isSalesDue)
        clock.now += AnalyticsStore.salesRetryDelay
        #expect(store.isSalesDue)
    }

    @Test func anotherVendorStartsOver() async {
        let clock = Clock()
        let store = store(clock)
        let services = FakeAnalyticsServices()
        services.sales.isRateLimited = true
        await store.refreshSales(services: services)
        store.setVendorNumber("85099999")
        #expect(store.settings.salesReadAgainAt == nil)
    }

    /// Asking doesn't help until the agreement is signed, but it isn't the
    /// key: the section doesn't say it can't read sales.
    @Test func anAgreementToSignIsntTheKeysRole() async {
        let store = store(Clock())
        let services = FakeAnalyticsServices()
        services.salesError = AppStoreConnectError.forbidden(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED", detail: "Sign it.")
        await store.refreshSales(services: services)
        #expect(!store.settings.keyCannotReadSales)
        #expect(store.salesError?.hasPrefix("Sales didn’t load. Apple has an agreement to sign.") == true)
    }

    @Test func aKeyThatCantReadSalesDoesntAskAgain() {
        let store = AnalyticsStore()
        store.load(sales: SalesArchive(), vendorNumber: "93207042", keyCannotReadSales: true)
        #expect(!store.hasNeverReadSales)
    }
}
