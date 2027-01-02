//
//  SampleLedgerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What was pushed in the Sample App shows as Lumen Journal's own, also
/// after Atlas is opened again.
@MainActor
@Suite("Sample App · ledger", .sampleStage)
struct SampleLedgerTests {
    private typealias Content = SampleStorePageContent
    private let content = Content.lumen(versionID: Content.editableVersionID)

    private func subtitle(_ text: String) -> PendingChange {
        let builder = ListingChangeBuilder(appID: SampleApps.AppID.lumen, ids: content.ids, versionString: content.version.versionString)
        let key = ListingFieldKey(.german, .subtitle)
        let id = content.ids.localizationID(for: key.locale, at: .app) ?? key.id
        let type = ListingChangeBuilder.appInfoLocalizationType
        return PendingChange(
            id: builder.changeID(for: key), appID: SampleApps.AppID.lumen, section: .storePage, group: "Store Page", title: key.title,
            oldValue: "", newValue: text,
            requests: [ListingChangeBuilder.patch(path: "/v1/\(type)/\(id)", type: type, id: id, attributes: [ListingField.subtitle.rawValue: text])]
        )
    }

    @Test func aPushedTextIsTheStorePagesOwn() {
        let ledger = SampleLedger(folder: SampleFolder(root: nil))
        ledger.keep(subtitle("Erste Fassung"))
        ledger.keep(subtitle("Zweite Fassung"))
        #expect(ledger.record.pushed.count == 1, "The newest push of a field wins")
        #expect(ledger.applying(to: content, appID: SampleApps.AppID.lumen).texts[.german]?[.subtitle] == "Zweite Fassung")
        #expect(ledger.applying(to: content, appID: "another").texts[.german]?[.subtitle] == content.texts[.german]?[.subtitle])
    }

    @Test func aPushedOrderOfPlansIsTheGroupsOwn() throws {
        let app = SampleApps.lumen
        let catalog = SamplePricingCatalog.catalog(for: app.id)
        let levels = SubscriptionLevels.make(group: catalog.groups[0], in: ChangeQueue(), appID: app.id)
        let moves = [SamplePricingCatalog.lumenMonthlyID: 2]
        let ledger = SampleLedger(folder: SampleFolder(root: nil))
        try ledger.keep(#require(SubscriptionLevelsChangeBuilder(app: app).change(levels: moves, in: levels)))
        let pushed = ledger.applying(to: catalog)
        #expect(pushed.product(id: SamplePricingCatalog.lumenMonthlyID)?.groupLevel == 2)
        #expect(pushed.product(id: SamplePricingCatalog.lumenAnnualID)?.groupLevel == 1)
    }

    /// A pushed schedule is what the next read finds: today's price and the
    /// one from a later day.
    @Test func aPushedPriceScheduleIsTheAppsOwn() async throws {
        let app = SampleApps.lumen
        let ledger = SampleLedger(folder: SampleFolder(root: nil))
        let services = SampleAppPriceAvailabilityServices(ledger: ledger)
        let state = try await services.appPrice(for: app)
        let point = try #require(SampleAppPriceAvailabilityServices.ladder(territoryID: "USA").points.first { $0.customerPrice == Decimal(string: "3.99") })
        ledger.keep(AppPriceChangeBuilder(app: app).change(point: point, in: .unitedStates, from: "2099-02-01", replacing: state))

        let current = try #require(try await services.appPrice(for: app).current)
        #expect(current.point == state.current?.point)
        #expect(current.scheduled.map(\.startDay) == ["2099-02-01"])
        #expect(current.scheduled.first?.point == point)
    }

    @Test func anInAppPurchasesPushedPricesShow() throws {
        let app = SampleApps.lumen
        let product = try #require(SamplePricingCatalog.catalog(for: app.id).product(id: SamplePricingCatalog.lumenLifetimeID))
        let sheet = SamplePriceSheets.sheet(for: product, commission: .smallBusiness, canReadSales: true)
        let points = try #require(sheet.ladders["BRA"]?.points)
        let today = try #require(sheet.prices["BRA"]?.current.customerPrice)
        let lower = try #require(points.last { $0.customerPrice < today })
        let prices = InAppPurchaseCountryPrices(appID: app.id, product: product, sheet: sheet)
        let edits: [String: CountryPriceEdit] = ["BRA": .price(lower.customerPrice)]
        let ledger = SampleLedger(folder: SampleFolder(root: nil))

        try ledger.keep(#require(prices.change(edits: edits, startDay: "2099-02-01", ladder: { sheet.ladders[$0] }, source: .you)))
        let later = ledger.applyingSchedule(to: sheet)
        #expect(later.prices["BRA"]?.current.customerPrice == today)
        #expect(later.scheduled["BRA"] == ScheduledPrice(startDay: "2099-02-01", point: lower))

        try ledger.keep(#require(prices.change(edits: edits, startDay: nil, ladder: { sheet.ladders[$0] }, source: .you)))
        let now = ledger.applyingSchedule(to: sheet)
        #expect(now.prices["BRA"]?.current == lower)
        #expect(now.scheduled.isEmpty)
        #expect(now.manualTerritoryIDs?.contains("BRA") == true)
    }

    @Test func itOutlivesTheApp() {
        let root = URL.temporaryDirectory.appending(path: "SampleLedgerTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = SampleFolder(root: root)
        let ledger = SampleLedger(folder: folder)
        let state = SampleReleaseState(.prepare, review: SampleReviewSnapshots.snapshot())
        ledger.follow(state)
        ledger.keep(subtitle("Bleibt"))
        state.move(to: .waiting)

        let again = SampleLedger(folder: folder)
        #expect(again.record.pushed.map(\.newValue) == ["Bleibt"])
        #expect(again.record.phase == .waiting)
        let next = SampleReleaseState(.prepare, review: SampleReviewSnapshots.snapshot())
        again.follow(next)
        #expect(next.phase == .waiting)
    }
}
