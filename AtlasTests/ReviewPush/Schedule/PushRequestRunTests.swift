//
//  PushRequestRunTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The requests of one change that don't wait for each other, and pushing
/// them a few at once: a price test's countries, each with its own two
/// prices in order, and a retry that sends only what's missing.
@MainActor
@Suite("Requests of a change side by side")
struct PushRequestRunTests {
    private static let countries = ["USA", "BRA", "IND", "GBR", "DEU", "FRA", "JPN", "CAN", "MEX", "ESP"]

    /// The test price now and the old one back, as `PriceTestChanges` sends.
    private static func prices(_ country: String) -> [PushRequest] {
        ["now", "back"].compactMap { point in
            try? PushRequest.json(.post, "/v1/subscriptionPrices", SubscriptionPriceCreateRequest(
                subscriptionID: "sub1", territoryID: country, pricePointID: "\(point)-\(country)"
            ))
        }
    }

    private static func text(_ locale: String) -> PushRequest {
        let body = #"{"data":{"type":"appEventLocalizations","attributes":{"locale":"\#(locale)"}}}"#
        return PushRequest(method: .post, path: "/v1/appEventLocalizations", body: Data(body.utf8))
    }

    private static func change(_ requests: [PushRequest]) -> PendingChange {
        var change = PushFixtures.listing("pricetest")
        change.requests = requests
        return change
    }

    private static func body(_ request: PushRequest) -> String {
        request.body.flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    // MARK: - Finding them

    @Test func eachCountryIsALaneWithItsRequestsInOrder() throws {
        let run = try #require(PushRequestRun.runs(in: ["USA", "BRA"].flatMap(Self.prices)).first)
        #expect(run.kind == .countries)
        #expect(run.range == 0..<4)
        #expect(run.lanes == [.init(partID: "USA", steps: [0, 1]), .init(partID: "BRA", steps: [2, 3])])
        #expect(run.namesParts)
    }

    @Test func languagesGoAfterTheEventThatMakesThem() {
        let event = PushRequest(method: .post, path: "/v1/appEvents", body: Data("{}".utf8))
        let runs = PushRequestRun.runs(in: [event, Self.text("en-US"), Self.text("de-DE")])
        #expect(runs.count == 1)
        #expect(runs.first?.range == 1..<3)
        #expect(runs.first?.kind == .languages)
    }

    @Test func oneCountryOrOneRequestIsNoRun() {
        #expect(PushRequestRun.runs(in: Self.prices("USA")).isEmpty)
        #expect(PushRequestRun.runs(in: [Self.text("en-US")]).isEmpty)
        #expect(PushRequestRun.runs(in: []).isEmpty)
    }

    /// They share a page version, so they stay in order.
    @Test func productPageLanguagesAreNotARun() {
        let page = PushRequest(method: .post, path: ProductPageLocaleWrite.path, body: Data("{}".utf8))
        #expect(PushRequestRun.runs(in: [page, page]).isEmpty)
    }

    // MARK: - Pushing them

    private func push(_ change: PendingChange, via transport: SideBySideTransport) async -> PushController {
        let queue = ChangeQueue()
        let controller = PushController(queue: queue, history: PushHistory(), transport: transport)
        queue.upsert(change)
        controller.push(queue.changes)
        await controller.waitUntilFinished()
        return controller
    }

    @Test func countriesGoAFewAtOnceAndEachKeepsItsOrder() async throws {
        let transport = SideBySideTransport()
        let controller = await push(Self.change(Self.countries.flatMap(Self.prices)), via: transport)
        #expect(controller.doneCount == 1)
        #expect(transport.sent.count == 20)
        #expect(transport.mostInFlight > 1)
        #expect(transport.mostInFlight <= PushSchedule.concurrentRequests)
        let bodies = transport.sent.map(Self.body)
        for country in Self.countries {
            let now = try #require(bodies.firstIndex { $0.contains("now-\(country)") })
            let back = try #require(bodies.firstIndex { $0.contains("back-\(country)") })
            #expect(now < back, "\(country)")
        }
        let item = try #require(controller.items.first)
        #expect(item.parts[0]?.doneCount == 10)
        #expect(item.sentAhead.isEmpty)
        #expect(item.sentRequestCount == 20)
    }

    @Test func aRetrySendsOnlyWhatsMissing() async {
        let transport = SideBySideTransport(refusedOnce: ["back-BRA"])
        let controller = await push(Self.change(Self.countries.flatMap(Self.prices)), via: transport)
        #expect(controller.doneCount == 0)
        #expect(controller.items.first?.parts[0]?.refusedCount == 1)

        controller.retryFailed()
        await controller.waitUntilFinished()
        #expect(controller.doneCount == 1)
        // Every request once, and the refused one again.
        let bodies = transport.sent.map(Self.body)
        #expect(bodies.count == 21)
        #expect(bodies.count { $0.contains("back-BRA") } == 2)
        #expect(bodies.count { $0.contains("now-BRA") } == 1)
    }

    // MARK: - What was sent

    @Test func requestsSentAheadCountOnceTheOnesBeforeThemWent() {
        var item = PushItem(change: Self.change(["USA", "BRA"].flatMap(Self.prices)))
        item.noteSent(2)
        item.noteSent(1)
        #expect(item.sentRequestCount == 0)
        #expect(item.hasSentAny)
        #expect(item.hasSent(2))
        #expect(!item.hasSent(0))
        item.noteSent(0)
        #expect(item.sentRequestCount == 3)
        #expect(item.sentAhead.isEmpty)
        item.forgetProgress()
        #expect(!item.hasSentAny)
    }

    /// Edited since: what went no longer lines up, wherever it was.
    @Test func anEditedChangeIsComparedWhereItSent() {
        let change = Self.change(["USA", "BRA"].flatMap(Self.prices))
        var item = PushItem(change: change)
        item.noteSent(2)
        #expect(PushController.sentTheSameRequests(item, as: change))
        var unsentEdited = change
        unsentEdited.requests[0] = Self.text("en-US")
        #expect(PushController.sentTheSameRequests(item, as: unsentEdited))
        var sentEdited = change
        sentEdited.requests[2] = Self.text("en-US")
        #expect(!PushController.sentTheSameRequests(item, as: sentEdited))
        var shorter = change
        shorter.requests.removeLast(2)
        #expect(!PushController.sentTheSameRequests(item, as: shorter))
    }
}
