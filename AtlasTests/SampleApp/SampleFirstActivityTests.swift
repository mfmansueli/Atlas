//
//  SampleFirstActivityTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A Sample App folder saved by its first version gets today's Activity,
/// unless the person changed something its two pushes were about.
@MainActor
@Suite("Sample App · the first Activity", .sampleStage)
struct SampleFirstActivityTests {
    private typealias Content = SampleStorePageContent

    private static let lumen = SampleApps.AppID.lumen

    private static func date(_ month: Int, _ day: Int) -> Date {
        Calendar.gmtGregorian.date(from: DateComponents(year: 2026, month: month, day: day, hour: 14)) ?? .now
    }

    private static func record(on date: Date, pushed: [PendingChange]) -> PushRecord {
        PushRecord(date: date, appID: lumen, appName: SampleApps.lumen.name, title: PushRecord.title(for: pushed), pushed: pushed)
    }

    /// 24 texts, as the first version saved them.
    private static var firstTexts: PushRecord {
        let subtitles: [(StoreLocale, String)] = [
            (.german, "Tagebuch für jeden Tag"), (.french, "Votre journal de tous les jours"), (.japanese, "毎日の日記"), (.korean, "매일 쓰는 일기"),
            (.italian, "Il diario di ogni giorno"), (.spanishSpain, "Tu diario de cada día"), (.dutch, "Je dagboek voor elke dag"),
            (.swedish, "Din dagbok för varje dag"),
        ]
        let content = Content.lumen(versionID: Content.editableVersionID)
        let builder = ListingChangeBuilder(appID: lumen, ids: content.ids, versionString: content.version.versionString)
        let fields: [ListingField] = [.subtitle, .promotionalText, .keywords]
        return record(on: date(10, 12), pushed: subtitles.flatMap { locale, older in
            fields.map { field in
                let key = ListingFieldKey(locale, field)
                return PendingChange(
                    id: builder.changeID(for: key), appID: lumen, section: .storePage, group: "Store Page", title: key.title,
                    oldValue: field == .subtitle ? older : "", newValue: "now", requests: []
                )
            }
        })
    }

    private static func price(_ territoryID: String, point: String) throws -> PendingChange {
        let product = SamplePricingCatalog.lumenAnnualID
        return try PendingChange(
            id: PriceChangeFactory.changeID(productID: product, territoryID: territoryID), appID: lumen, section: .subscriptionPricing,
            group: "Subscription Pricing", title: territoryID, oldValue: "2", newValue: "1",
            requests: [.json(.post, "/v1/subscriptionPrices", SubscriptionPriceCreateRequest(
                subscriptionID: product, territoryID: territoryID, pricePointID: "\(territoryID)-\(point)", preserveCurrentPrice: true
            ))]
        )
    }

    private static func firstPrices() throws -> PushRecord {
        try record(on: date(7, 14), pushed: ["MEX", "TUR", "IND"].map { try price($0, point: "new") })
    }

    /// What the person pushes in the sample: a text of the first two pushes
    /// or another one.
    private static func own(_ id: String = "own") -> PushRecord {
        record(on: date(11, 15), pushed: [PendingChange(
            id: id, appID: lumen, section: .storePage, group: "Store Page", title: "What’s New", oldValue: "", newValue: "Ciao", requests: []
        )])
    }

    private func history(_ records: [PushRecord]) -> PushHistory {
        PushHistory(records: records)
    }

    @Test func theFirstTwoPushesGiveWayToTodays() throws {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let history = try history([Self.firstTexts, Self.firstPrices()])
        let prices = PriceChangeHistoryStore()
        SampleFirstActivity.refresh(history, prices: prices, queued: [])

        #expect(history.records.map(\.title) == SamplePushHistory.records.map(\.title))
        #expect(history.records.map(\.date) == SamplePushHistory.records.map(\.date))
        #expect(!prices.history(for: Self.lumen).records.isEmpty, "Pricing knows the three prices, as in a new sample")

        let refreshed = history.records
        SampleFirstActivity.refresh(history, prices: prices, queued: [])
        #expect(history.records == refreshed, "Once")
    }

    @Test func whatThePersonPushedStays() throws {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let own = Self.own()
        let history = try history([own, Self.firstTexts, Self.firstPrices()])
        SampleFirstActivity.refresh(history, prices: PriceChangeHistoryStore(), queued: [])
        #expect(history.records.contains(own))
        #expect(history.records.count == SamplePushHistory.records.count + 1)
    }

    @Test func aTextThePersonPushedAgainKeepsTheOldActivity() throws {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let texts = Self.firstTexts
        let records = try [Self.own(#require(texts.pushed.first).id), texts, Self.firstPrices()]
        let history = history(records)
        SampleFirstActivity.refresh(history, prices: PriceChangeHistoryStore(), queued: [])
        #expect(history.records == records)
    }

    @Test func aPriceWaitingToBeRestoredKeepsTheOldActivity() throws {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let records = try [Self.firstTexts, Self.firstPrices()]
        let history = history(records)
        try SampleFirstActivity.refresh(history, prices: PriceChangeHistoryStore(), queued: [Self.price("TUR", point: "old")])
        #expect(history.records == records)
    }

    /// The whole way: a folder from before opens with today's Activity, and
    /// saves it.
    @Test func aFolderFromBeforeOpensWithTodays() throws {
        let root = URL.temporaryDirectory.appending(path: "SampleFirstActivityTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = SampleFolder(root: root)
        let file = try #require(folder.url("PushHistory.json"))
        let before = PushHistory(fileURL: file)
        try before.add(Self.firstPrices())
        before.add(Self.firstTexts)

        let sample = SampleWorkspace(folder: folder, day: SampleOpening.newYear, pushDelay: .zero)
        defer { SampleStage.close() }
        #expect(sample.history.records.map(\.title) == SamplePushHistory.records.map(\.title))
        #expect(PushHistory(fileURL: file).records.map(\.title) == sample.history.records.map(\.title))
    }
}
