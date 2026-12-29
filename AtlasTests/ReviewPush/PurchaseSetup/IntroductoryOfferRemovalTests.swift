//
//  IntroductoryOfferRemovalTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Deleting or ending a subscription's introductory offer in every
/// territory, and replacing it: the queued step, what the push sends, and
/// a retry that carries on.
@MainActor
@Suite("IntroductoryOfferRemoval")
struct IntroductoryOfferRemovalTests {
    private let queue = ChangeQueue()
    private let history = PushHistory()
    private static let product = IntroductoryOfferChangeBuilderTests.monthly
    private static let app = IntroductoryOfferChangeBuilderTests.app
    private static let day = NewIntroductoryOffer.day(from: "2026-12-31") ?? .now

    /// The subscription's offers, `[id: (startDate, endDate)]`.
    private static func offers(_ offers: [(id: String, start: String?, end: String?)]) -> Data {
        let items = offers.map { offer in
            let start = offer.start.map { #""\#($0)""# } ?? "null"
            let end = offer.end.map { #""\#($0)""# } ?? "null"
            return #"{"id":"\#(offer.id)","attributes":{"startDate":\#(start),"endDate":\#(end)}}"#
        }
        return Data(#"{"data":[\#(items.joined(separator: ","))]}"#.utf8)
    }

    private func push(_ change: PendingChange, via transport: FakePushTransport) async -> PushController {
        let controller = PushController(queue: queue, history: history, transport: transport)
        queue.upsert(change)
        controller.push(queue.changes)
        await controller.waitUntilFinished()
        return controller
    }

    @Test func theQueuedStepReadsBackAsItWasMade() {
        let delete = IntroductoryOfferRemoval(subscriptionID: "sub1", action: .delete)
        #expect(delete.request.method == .delete)
        #expect(delete.request.path == "/v1/subscriptions/sub1/introductoryOffers")
        #expect(IntroductoryOfferRemoval(delete.request) == delete)

        let end = IntroductoryOfferRemoval(subscriptionID: "sub1", action: .end(Self.day))
        #expect(end.request.method == .patch)
        #expect(IntroductoryOfferRemoval(end.request) == end)

        // Apple's own requests aren't mistaken for it.
        #expect(IntroductoryOfferRemoval(PushRequest(method: .delete, path: "/v1/subscriptionIntroductoryOffers/o1", body: nil)) == nil)
        let create = IntroductoryOfferEverywhere(subscriptionID: "sub1", offer: .init(mode: .freeTrial, duration: .oneWeek))
        #expect(IntroductoryOfferRemoval(create.request) == nil)
    }

    @Test func deletingRemovesEveryTerritorysOfferAndToleratesOnesAlreadyGone() async throws {
        let step = IntroductoryOfferRemoval(subscriptionID: "sub1", action: .delete)
        let transport = FakePushTransport(
            failures: ["/v1/subscriptionIntroductoryOffers/o2": AppStoreConnectError.notFound(detail: nil)],
            remote: [step.offersPath: Self.offers([("o1", nil, nil), ("o2", nil, nil), ("o3", "2026-12-01", nil)])]
        )
        var parts = PushStepParts(.countries)
        try await step.send(via: transport, slots: PushSlots(), report: { parts.apply($0) }, note: { _ in })
        #expect(transport.sent.map(\.method) == [.delete, .delete, .delete])
        #expect(Set(transport.sent.map(\.path)) == Set(["o1", "o2", "o3"].map(IntroductoryOfferRemoval.offerPath)))
        #expect(parts.doneCount == 3)
        #expect(parts.count == 3)
    }

    /// 30 countries, never more than the push's requests at once.
    @Test func countriesGoAFewAtOnce() async throws {
        let transport = IntroductoryOffersTransport(territories: 30, offered: (1...30).map(StartingPricesTransport.territory))
        let step = IntroductoryOfferRemoval(subscriptionID: IntroductoryOffersTransport.subscriptionID, action: .delete)
        var parts = PushStepParts(.countries)
        try await step.send(via: transport, slots: PushSlots(), report: { parts.apply($0) }, note: { _ in })
        #expect(transport.sent.count == 30)
        #expect(transport.offered.isEmpty)
        #expect(transport.mostInFlight > 1)
        #expect(transport.mostInFlight <= PushSchedule.concurrentRequests)
        #expect(parts.doneCount == 30)
        #expect(parts.parts.map(\.id).contains("T001"), "Countries, not the offers' IDs")
    }

    /// A refused one stops the rest: a replacement never leaves more
    /// countries without an offer than it has to.
    @Test func aRefusedCountryStopsTheRest() async {
        let transport = IntroductoryOffersTransport(
            territories: 30, offered: (1...30).map(StartingPricesTransport.territory), refused: ["T001"]
        )
        let step = IntroductoryOfferRemoval(subscriptionID: IntroductoryOffersTransport.subscriptionID, action: .delete)
        var parts = PushStepParts(.countries)
        do {
            try await step.send(via: transport, slots: PushSlots(), report: { parts.apply($0) }, note: { _ in })
            Issue.record("Expected the refusal")
        } catch {
            #expect(error as? AppStoreConnectError == IntroductoryOffersTransport.refusal)
        }
        #expect(transport.sent.count < 30)
        #expect(parts.refusedCount == 1)
        #expect(parts.stopped.parts.contains { $0.state == .notSent })
    }

    @Test func endingSetsTheDaySkipsOnesEndingSoonerAndDeletesOnesThatWouldNeverStart() async throws {
        let step = IntroductoryOfferRemoval(subscriptionID: "sub1", action: .end(Self.day))
        let transport = FakePushTransport(remote: [step.offersPath: Self.offers([
            ("o1", nil, nil),
            ("o2", nil, "2026-12-15"),
            ("o3", "2027-01-10", nil),
            ("o4", "2026-12-01", "2027-02-01"),
        ])])
        var parts = PushStepParts(.countries)
        try await step.send(via: transport, slots: PushSlots(), report: { parts.apply($0) }, note: { _ in })
        #expect(parts.doneCount == 4, "The one ending sooner is done already")
        // A few at once, so in any order.
        let sent = transport.sent.sorted { $0.path < $1.path }
        #expect(sent.map(\.path) == ["o1", "o3", "o4"].map(IntroductoryOfferRemoval.offerPath))
        #expect(sent.map(\.method) == [.patch, .delete, .patch])
        let data = PushPagedRead.body(of: sent[0])?["data"] as? [String: Any]
        #expect(data?["id"] as? String == "o1")
        #expect((data?["attributes"] as? [String: Any])?["endDate"] as? String == "2026-12-31")
    }

    @Test func replacingDeletesTheOldOfferBeforeCreatingTheNewOne() async throws {
        let trial = NewIntroductoryOffer(mode: .freeTrial, duration: .twoWeeks, territories: .chosen(["USA", "BRA"]))
        let change = IntroductoryOfferChangeBuilder(app: Self.app).change(
            for: trial, subscription: Self.product, replacing: "Free for 1 week · 2 countries or regions"
        )
        #expect(change.oldValue == "Free for 1 week · 2 countries or regions")
        #expect(change.requests.count == 2)
        #expect(IntroductoryOfferChangeBuilder.removal(in: change)?.action == .delete)
        #expect(IntroductoryOfferChangeBuilder.offer(in: change) == trial)

        let removal = try #require(IntroductoryOfferChangeBuilder.removal(in: change))
        let transport = FakePushTransport(remote: [removal.offersPath: Self.offers([("o1", nil, nil), ("o2", nil, nil)])])
        let controller = await push(change, via: transport)

        #expect(controller.doneCount == 1)
        let sent = transport.sent
        #expect(sent.map(\.method) == [.delete, .delete, .post, .post])
        #expect(sent.suffix(2).allSatisfy { $0.path == IntroductoryOfferEverywhere.path })
    }

    @Test func endingAndDeletingAreTheOffersOneChange() {
        let builder = IntroductoryOfferChangeBuilder(app: Self.app)
        let ending = builder.ending("Free for 1 week · 5 countries or regions", on: Self.day, subscription: Self.product)
        let deletion = builder.deletion("Free for 1 week · 5 countries or regions", subscription: Self.product)
        let id = IntroductoryOfferChangeBuilder.changeID(appID: Self.app.id, productID: Self.product.productID)
        #expect(ending.id == id)
        #expect(deletion.id == id)
        #expect(ending.newValue.contains("2026-12-31"))
        #expect(IntroductoryOfferChangeBuilder.removal(in: ending)?.action == .end(Self.day))
        #expect(IntroductoryOfferChangeBuilder.removal(in: deletion)?.action == .delete)
        #expect(IntroductoryOfferChangeBuilder.offer(in: deletion) == nil)
        #expect(PurchaseSetupQueue.isSetup(deletion))

        queue.upsert(ending)
        queue.upsert(deletion)
        #expect(queue.changes.count == 1)
        #expect(queue.change(id: id)?.newValue == deletion.newValue)
    }

    @Test func anEndBeforeTodayIsRefused() {
        let today = NewIntroductoryOffer.day(from: "2026-11-29") ?? .now
        #expect(NewIntroductoryOffer.endProblems(on: NewIntroductoryOffer.day(from: "2026-11-28") ?? .now, today: today) == [.endsBeforeToday])
        #expect(NewIntroductoryOffer.endProblems(on: today, today: today).isEmpty)
        #expect(NewIntroductoryOffer.endProblems(on: Self.day, today: today).isEmpty)
    }
}
