//
//  IntroductoryOfferBatchTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An introductory offer in every country: a few batched `PATCH`es, or one
/// `POST` per country, a few at once, when App Store Connect refuses them
/// or the subscription has offers already. A refused country doesn't cost
/// the others theirs.
@MainActor
@Suite("Introductory offers · batches and the fallback")
struct IntroductoryOfferBatchTests {
    private let step = IntroductoryOfferEverywhere(
        subscriptionID: IntroductoryOffersTransport.subscriptionID, offer: NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek)
    )

    private static func country(_ index: Int) -> String { StartingPricesTransport.territory(index) }

    /// Sends it: the refusal of a batch, what each country ended as, and
    /// the error that ended it.
    private func send(
        via transport: IntroductoryOffersTransport, batches: Bool = true
    ) async -> (refusal: AppStoreConnectError?, parts: PushStepParts, error: (any Error)?) {
        var parts = PushStepParts(.countries)
        do {
            let refusal = try await step.send(
                via: transport, slots: PushSlots(), batches: batches, settle: .milliseconds(1), report: { parts.apply($0) }, note: { _ in }
            )
            return (refusal, parts, nil)
        } catch {
            return (nil, parts, error)
        }
    }

    // MARK: - The batched write

    @Test func aBatchIsOnePatchOfTheSubscriptionWithInlineOffers() throws {
        let paid = IntroductoryOfferEverywhere(subscriptionID: "sub1", offer: IntroductoryOfferChangeBuilderTests.paid)
        let request = paid.batch(["USA", "BRA"], points: ["USA": "u4", "BRA": "b4"])
        #expect(request.method == .patch)
        #expect(request.path == "/v1/subscriptions/sub1")
        let data = try #require(PushPagedRead.body(of: request)?["data"] as? [String: Any])
        #expect(data["type"] as? String == "subscriptions")
        #expect(data["id"] as? String == "sub1")
        let links = ((data["relationships"] as? [String: Any])?["introductoryOffers"] as? [String: Any])?["data"] as? [[String: Any]] ?? []
        #expect(links.compactMap { $0["id"] as? String } == ["${offer1}", "${offer2}"])

        let inline = IntroductoryOffersTransport.included(request)
        #expect(inline.compactMap { $0["id"] as? String } == ["${offer1}", "${offer2}"])
        #expect(inline.allSatisfy { $0["type"] as? String == "subscriptionIntroductoryOffers" })
        #expect(inline.compactMap { PushPagedRead.relationshipID("territory", of: $0) } == ["USA", "BRA"])
        #expect(inline.compactMap { PushPagedRead.relationshipID("subscriptionPricePoint", of: $0) } == ["u4", "b4"])
        #expect(inline.compactMap { PushPagedRead.relationshipID("subscription", of: $0) } == ["sub1", "sub1"])
        #expect(inline.allSatisfy { ($0["attributes"] as? [String: Any])?["numberOfPeriods"] as? Int == 3 })
    }

    @Test func everyCountryGoesInPatchesOfFifty() async {
        let transport = IntroductoryOffersTransport()
        let result = await send(via: transport)
        #expect(result.error == nil)
        #expect(result.refusal == nil)
        #expect(transport.patches.map { IntroductoryOffersTransport.included($0).count } == [50, 50, 50, 25])
        #expect(transport.posts.isEmpty)
        #expect(transport.offered.count == 175)
        #expect(result.parts.doneCount == 175)
    }

    /// Refused: one `POST` per country, never more than the push's requests
    /// at once.
    @Test func aRefusedBatchFallsBackToOnePostPerCountryAFewAtOnce() async {
        let transport = IntroductoryOffersTransport(patchFailure: IntroductoryOffersTransport.refusal)
        let result = await send(via: transport)
        #expect(result.error == nil)
        #expect(result.refusal == IntroductoryOffersTransport.refusal)
        #expect(transport.patches.count == 1)
        #expect(transport.posts.count == 175)
        #expect(transport.mostInFlight > 1)
        #expect(transport.mostInFlight <= PushSchedule.concurrentRequests)
        #expect(result.parts.doneCount == 175)
    }

    @Test func aRefusalAfterABatchPostsOnlyWhatsLeft() async {
        let transport = IntroductoryOffersTransport(patchFailure: IntroductoryOffersTransport.refusal, failingPatch: 2)
        let result = await send(via: transport)
        #expect(result.refusal == IntroductoryOffersTransport.refusal)
        #expect(transport.posts.count == 125)
        #expect(transport.offered.count == 175)
    }

    /// Apple doesn't say whether a `PATCH` adds to the offers or replaces
    /// them: what's missing afterward is posted, so no country is lost.
    @Test func countriesABatchReplacedArePosted() async {
        let transport = IntroductoryOffersTransport(replaces: true)
        let result = await send(via: transport)
        #expect(result.error == nil)
        #expect(transport.posts.count == 150)
        #expect(transport.offered.count == 175)
        #expect(result.parts.doneCount == 175)
    }

    @Test func offersThatShowLateArentMadeTwice() async {
        let transport = IntroductoryOffersTransport(territories: 60, lateReads: 1)
        let result = await send(via: transport)
        #expect(result.error == nil)
        #expect(transport.posts.isEmpty)
        #expect(result.parts.doneCount == 60)
    }

    @Test func aRateLimitedBatchStopsInsteadOfFallingBack() async {
        let transport = IntroductoryOffersTransport(patchFailure: AppStoreConnectError.rateLimited)
        let result = await send(via: transport)
        #expect(result.error as? AppStoreConnectError == .rateLimited)
        #expect(transport.posts.isEmpty)
        #expect(result.parts.parts.first?.state == .notSent)
    }

    // MARK: - One request per country

    /// A `PATCH` could take the place of the offers that are there.
    @Test func aSubscriptionWithOffersIsNeverPatched() async {
        let transport = IntroductoryOffersTransport(territories: 40, offered: [Self.country(1), Self.country(2)])
        let result = await send(via: transport)
        #expect(result.error == nil)
        #expect(transport.patches.isEmpty)
        #expect(transport.posts.count == 38)
        #expect(result.parts.doneCount == 40)
    }

    @Test func aFewCountriesDontNeedABatch() async {
        let transport = IntroductoryOffersTransport(territories: PushSchedule.concurrentRequests)
        _ = await send(via: transport)
        #expect(transport.patches.isEmpty)
        #expect(transport.posts.count == PushSchedule.concurrentRequests)
    }

    @Test func aRefusedCountryDoesntCostTheOthersTheirs() async throws {
        let transport = IntroductoryOffersTransport(territories: 40, refused: [Self.country(2), Self.country(30)])
        let result = await send(via: transport, batches: false)
        let refused = try #require(result.error as? PushStepPartsRefused)
        #expect(Set(refused.ids) == [Self.country(2), Self.country(30)])
        #expect(refused.reason == IntroductoryOffersTransport.refusal.pushFailureText)
        #expect(transport.posts.count == 40)
        #expect(result.parts.doneCount == 38)
        #expect(result.parts.refusedCount == 2)

        // The retry sends only those two, and still names them.
        let again = await send(via: transport)
        #expect(transport.posts.count == 42)
        #expect(Set((again.error as? PushStepPartsRefused)?.ids ?? []) == [Self.country(2), Self.country(30)])
    }

    /// The request itself is wrong: Apple isn't asked 175 times.
    @Test func whenTheFirstOnesAreAllRefusedTheRestArentTried() async {
        let transport = IntroductoryOffersTransport(postFailure: IntroductoryOffersTransport.refusal)
        let result = await send(via: transport, batches: false)
        #expect(result.error as? AppStoreConnectError == IntroductoryOffersTransport.refusal)
        #expect(transport.posts.count == PushSchedule.concurrentRequests)
        #expect(result.parts.stopped.parts.last?.state == .notSent)
    }

    @Test func outOfRequestsStopsAtOnce() async {
        let transport = IntroductoryOffersTransport(postFailure: AppStoreConnectError.rateLimited)
        let result = await send(via: transport, batches: false)
        #expect(result.error as? AppStoreConnectError == .rateLimited)
        #expect(transport.posts.count <= PushSchedule.concurrentRequests)
        #expect(result.parts.refusedCount == 0, "Not sent, not refused")
    }
}
