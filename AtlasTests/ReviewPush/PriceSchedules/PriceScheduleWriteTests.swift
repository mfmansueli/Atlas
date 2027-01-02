//
//  PriceScheduleWriteTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A price schedule's push: it reads what App Store Connect has, changes
/// the queued countries in it and sends one `POST`, or nothing.
@MainActor
@Suite("Price schedules · push")
struct PriceScheduleWriteTests {
    private static let date = Date(timeIntervalSince1970: 1_798_891_200) // 2027-01-02, noon GMT
    private nonisolated static let owners: [PriceScheduleOwner] = [.app("app1"), .inAppPurchase("iap1")]

    private static func price(_ territoryID: String, _ point: String, from start: String? = nil, until end: String? = nil) -> ManualPrice {
        ManualPrice(territoryID: territoryID, pricePointID: point, startDay: start, endDay: end)
    }

    /// The U.S. price from February 1.
    private static func request(_ owner: PriceScheduleOwner) -> PushRequest {
        let before = ManualPriceSchedule(baseTerritoryID: "USA", prices: [price("USA", "p1")], today: "2027-01-02")
        var after = before
        after.set("p2", in: "USA", from: "2027-02-01")
        return owner.request(after, change: ManualPriceChange(from: before, to: after, startDay: "2027-02-01"))
    }

    private func send(_ request: PushRequest, via transport: FakePushTransport, on date: Date = date) async throws {
        try await #require(PriceScheduleWrite(request)).send(via: transport, today: date) { _ in }
    }

    @Test(arguments: owners)
    func itSendsWhatIsThereWithTheChange(_ owner: PriceScheduleOwner) async throws {
        let transport = FakePushTransport(remote: PriceScheduleAnswers.remote(owner, [
            Self.price("USA", "p1"), Self.price("BRA", "b1", until: "2027-06-01"), Self.price("BRA", "b2", from: "2027-06-01"),
        ]))
        try await send(Self.request(owner), via: transport)

        #expect(transport.fetched == [owner.schedulePath, owner.manualPricesPath(scheduleID: PriceScheduleAnswers.scheduleID)])
        #expect(transport.sent.count == 1)
        #expect(transport.sent.first?.path == owner.path)
        let body = try PriceScheduleBody(transport.sent.first)
        #expect(body.lines == ["BRA b1 now → 2027-06-01", "BRA b2 2027-06-01 → open", "USA p1 now → 2027-02-01", "USA p2 2027-02-01 → open"])
        #expect(body.object[PriceScheduleOwner.noteKey] == nil, "Atlas's note never goes to Apple")
    }

    @Test(arguments: owners)
    func aPriceSomebodyChangedSendsNothing(_ owner: PriceScheduleOwner) async {
        let transport = FakePushTransport(remote: PriceScheduleAnswers.remote(owner, [Self.price("USA", "p9")]))
        await #expect(throws: PriceScheduleStop.countryChanged(territoryID: "USA")) { try await send(Self.request(owner), via: transport) }
        #expect(transport.sent.isEmpty)
    }

    @Test(arguments: owners)
    func anotherBaseSendsNothing(_ owner: PriceScheduleOwner) async {
        let transport = FakePushTransport(remote: PriceScheduleAnswers.remote(owner, base: "BRA", [Self.price("BRA", "b1")]))
        await #expect(throws: PriceScheduleStop.baseChanged) { try await send(Self.request(owner), via: transport) }
        #expect(transport.sent.isEmpty)
    }

    /// A price without its country would be dropped by the new schedule.
    @Test(arguments: owners)
    func aPriceItCantReadSendsNothing(_ owner: PriceScheduleOwner) async {
        var remote = PriceScheduleAnswers.remote(owner, [Self.price("USA", "p1")])
        remote[owner.manualPricesPath(scheduleID: PriceScheduleAnswers.scheduleID)] = PriceScheduleAnswers.data(["data": [["type": "prices", "id": "x"]]])
        let transport = FakePushTransport(remote: remote)
        await #expect(throws: PriceScheduleStop.unreadable) { try await send(Self.request(owner), via: transport) }
        #expect(transport.sent.isEmpty)
    }

    @Test func aDayThatPassedStartsNow() async throws {
        let owner = PriceScheduleOwner.app("app1")
        let transport = FakePushTransport(remote: PriceScheduleAnswers.remote(owner, [Self.price("USA", "p1")]))
        try await send(Self.request(owner), via: transport, on: Self.date.addingTimeInterval(40 * 86400))
        #expect(try PriceScheduleBody(transport.sent.first).lines == ["USA p2 now → open"])
    }

    @Test func everyStopSaysWhatToDo() {
        let stops: [PriceScheduleStop] = [.baseChanged, .countryChanged(territoryID: "BRA"), .noBasePrice(territoryID: "USA"), .unreadable]
        #expect(stops.allSatisfy { $0.errorDescription?.contains("Pricing") == true })
    }

    /// A new in-app purchase's first price has no note: it goes as it is.
    @Test func aScheduleWithoutTheNoteIsntThisWrite() {
        let schedule = ManualPriceSchedule(baseTerritoryID: "USA", prices: [Self.price("USA", "p1")], today: "2027-01-02")
        #expect(PriceScheduleWrite(PriceScheduleOwner.inAppPurchase("iap1").request(schedule)) == nil)
    }

    @Test func aSchedulesRequestReadsBack() {
        let schedule = ManualPriceSchedule(
            baseTerritoryID: "USA", prices: [Self.price("USA", "p1", until: "2027-02-01"), Self.price("USA", "p2", from: "2027-02-01")], today: "2027-01-02"
        )
        for owner in Self.owners {
            #expect(PriceScheduleOwner.schedule(in: owner.request(schedule), today: "2027-01-02") == schedule)
        }
    }
}
