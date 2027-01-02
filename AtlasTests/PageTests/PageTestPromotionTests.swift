//
//  PageTestPromotionTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Use Version B…: the page first, then the version being prepared, and
/// what's said when only the page took it.
@MainActor
@Suite("Page test · using a version")
struct PageTestPromotionTests {
    private typealias Fixtures = PageTestFixtures

    private let failure = AppStoreConnectError.server(statusCode: 500, detail: nil)

    private func promotion(_ fake: FakePageTestRequests) -> PageTestPromotion {
        PageTestPromotion(requests: fake, calls: PageTestCalls(sleep: { _ in }))
    }

    @Test func thePageAlone() async {
        let fake = FakePageTestRequests()
        let promotion = promotion(fake)
        await promotion.use("tr-2", titled: "Version B", on: Fixtures.live, andOn: nil)
        #expect(promotion.outcome == .used)
        #expect(fake.log == ["promote tr-2 live"])
    }

    @Test func thePageThenTheVersionBeingPrepared() async {
        let fake = FakePageTestRequests()
        let promotion = promotion(fake)
        await promotion.use("tr-2", titled: "Version B", on: Fixtures.live, andOn: Fixtures.next)
        #expect(promotion.outcome == .used)
        #expect(fake.log == ["promote tr-2 live", "promote tr-2 next"])
        #expect(!promotion.isSending)
    }

    @Test func aPageAppleRefusedLeavesEverythingAsItWas() async {
        let fake = FakePageTestRequests(failures: ["promote tr-2 live": failure])
        let promotion = promotion(fake)
        await promotion.use("tr-2", titled: "Version B", on: Fixtures.live, andOn: Fixtures.next)
        guard case let .failed(copy)? = promotion.outcome else {
            Issue.record("\(String(describing: promotion.outcome)) isn't a failure")
            return
        }
        #expect(copy.summary.hasPrefix("Version B isn’t on your page."))
        #expect(fake.log == ["promote tr-2 live"], "The version being prepared isn't touched")
    }

    @Test func onlyTheVersionBeingPreparedIsTriedAgain() async {
        let fake = FakePageTestRequests(failures: ["promote tr-2 next": failure])
        let promotion = promotion(fake)
        await promotion.use("tr-2", titled: "Version B", on: Fixtures.live, andOn: Fixtures.next)
        guard case let .missed(version, copy)? = promotion.outcome else {
            Issue.record("\(String(describing: promotion.outcome)) didn't miss the version")
            return
        }
        #expect(version == Fixtures.next)
        #expect(copy.summary.hasPrefix("Version B is on your page. Version 1.4 still has its old screenshots."))

        fake.heal()
        await promotion.tryAgain("tr-2", titled: "Version B")
        #expect(promotion.outcome == .used)
        #expect(fake.log == ["promote tr-2 live", "promote tr-2 next", "promote tr-2 next"])
    }

    @Test func thereIsNothingToTryAgainOnceItsUsed() async {
        let fake = FakePageTestRequests()
        let promotion = promotion(fake)
        await promotion.tryAgain("tr-2", titled: "Version B")
        #expect(fake.log.isEmpty)
    }
}
