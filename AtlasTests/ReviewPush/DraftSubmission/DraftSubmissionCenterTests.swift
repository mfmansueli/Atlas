//
//  DraftSubmissionCenterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Review & Push's check of the draft submissions, and Take Out of Draft.
@MainActor
@Suite("Changes in a draft submission")
struct DraftSubmissionCenterTests {
    private typealias Fixtures = DraftSubmissionFixtures

    private func center(
        _ changes: [PendingChange], transport: FakeDraftSubmissionTransport
    ) -> (center: DraftSubmissionCenter, queue: ChangeQueue) {
        let queue = ChangeQueue(changes: changes)
        return (DraftSubmissionCenter(queue: queue) { transport }, queue)
    }

    @Test("What's in the draft waits with its reason, and the rest goes")
    func check() async {
        let transport = FakeDraftSubmissionTransport(
            items: [Fixtures.eventItem, Fixtures.pageItem, Fixtures.annualItem],
            versions: ["page": ["page-1", "page-2"], "annual": ["annual-2"], "monthly": ["monthly-1"]]
        )
        let changes = [
            Fixtures.artwork(), Fixtures.artwork(locale: "de-DE"), Fixtures.pageScreenshots(), Fixtures.inAppText("product.annual"),
            Fixtures.inAppText("product.monthly"), PushFixtures.listing("subtitle"),
        ]
        let (center, queue) = center(changes, transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(queue.changes.map { $0.blockedReason != nil } == [true, true, true, true, false, false])
        #expect(queue.changes[0].blockedReason == DraftSubmissionCenter.reason)
        #expect(center.items(for: Array(queue.changes.prefix(2))) == [Fixtures.eventItem], "One item for both languages")
        #expect(center.items(for: queue.changes) == [Fixtures.eventItem, Fixtures.pageItem, Fixtures.annualItem])
    }

    @Test("Without a draft submission it's one request, and nothing waits")
    func noDraft() async {
        let transport = FakeDraftSubmissionTransport(items: [])
        let (center, queue) = center([Fixtures.artwork(), Fixtures.pageScreenshots()], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(transport.fetched.count == 1)
        #expect(transport.fetched[0].contains("filter[state]=READY_FOR_REVIEW"))
        #expect(queue.changes.allSatisfy { !$0.isBlocked })
    }

    @Test("Nothing to look for asks for nothing")
    func nothingToCheck() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem])
        let (center, _) = center([PushFixtures.price("BRA")], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(transport.fetched.isEmpty)
    }

    @Test("Versions are read only for the kinds the draft holds")
    func readsOnlyWhatMatters() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem])
        let (center, _) = center([Fixtures.artwork(), Fixtures.pageScreenshots(), Fixtures.inAppText("product.annual")], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(transport.fetched.count == 2)
    }

    @Test("Taken out of the draft, its changes go again")
    func takeOut() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem, Fixtures.annualItem], versions: ["annual": ["annual-2"]])
        let (center, queue) = center([Fixtures.artwork(), Fixtures.inAppText("product.annual")], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(await center.takeOut([Fixtures.eventItem], appID: Fixtures.app))
        #expect(transport.deleted == ["/v1/reviewSubmissionItems/i-event"])
        #expect(queue.changes.map(\.isBlocked) == [false, true])
        #expect(center.items(for: queue.changes) == [Fixtures.annualItem])
        #expect(!center.isTakingOut([Fixtures.eventItem]))
    }

    @Test("Apple refusing it keeps the block and says so, with Apple's words in Details")
    func takeOutRefused() async throws {
        let refusal = AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "Not in a valid state.")
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem], deleteFailure: refusal)
        let (center, queue) = center([Fixtures.artwork()], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(await !center.takeOut([Fixtures.eventItem], appID: Fixtures.app))
        #expect(queue.changes[0].isBlocked)
        let copy = try RefreshProblem.copy(fromText: #require(center.problem(with: [Fixtures.eventItem])))
        #expect(!copy.summary.contains("STATE_ERROR"))
        #expect(copy.details?.contains("Not in a valid state.") == true)
        #expect(center.problem(with: [Fixtures.pageItem]) == nil)
    }

    @Test("One that's out already is fine")
    func alreadyOut() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem], deleteFailure: .notFound(detail: nil))
        let (center, queue) = center([Fixtures.artwork()], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(await center.takeOut([Fixtures.eventItem], appID: Fixtures.app))
        #expect(!queue.changes[0].isBlocked)
    }

    @Test("Taken out in App Store Connect meanwhile: the next check frees it")
    func freedByTheNextCheck() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.eventItem])
        let (center, queue) = center([Fixtures.artwork()], transport: transport)
        await center.check(appID: Fixtures.app)
        transport.setItems([])
        await center.check(appID: Fixtures.app)
        #expect(!queue.changes[0].isBlocked)
    }

    @Test("A read that fails changes nothing")
    func readFails() async {
        var blocked = Fixtures.artwork()
        blocked.blockedReason = DraftSubmissionCenter.reason
        let transport = FakeDraftSubmissionTransport(items: [], readFailure: .server(statusCode: 500, detail: "Down"))
        let (center, queue) = center([blocked, Fixtures.pageScreenshots()], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(queue.changes.map(\.isBlocked) == [true, false])
    }

    @Test("One owner that can't be read keeps what was known, and the others are settled")
    func oneReadFails() async {
        var blocked = Fixtures.inAppText("product.annual")
        blocked.blockedReason = DraftSubmissionCenter.reason
        let transport = FakeDraftSubmissionTransport(
            items: [Fixtures.eventItem, Fixtures.annualItem], versions: ["annual": ["annual-2"]], unreadable: ["annual"]
        )
        let (center, queue) = center([Fixtures.artwork(), blocked], transport: transport)
        await center.check(appID: Fixtures.app)
        #expect(queue.changes.map(\.isBlocked) == [true, true])
        #expect(center.items(for: queue.changes) == [Fixtures.eventItem])
    }

    @Test("A change's own problem stays before the draft's")
    func ownProblemFirst() {
        var change = Fixtures.pageScreenshots()
        change.blockedReason = "A set has 1 to 10 screenshots."
        let settled = DraftSubmissionCenter.settled(change, found: [.page("page"): Fixtures.pageItem])
        #expect(settled.blockedReason == "A set has 1 to 10 screenshots.")
        #expect(DraftSubmissionCenter.settled(change, found: [:]).blockedReason == "A set has 1 to 10 screenshots.")
    }

    @Test("An App Store version in the draft: its App Previews and its screenshots' banner")
    func version() async {
        let transport = FakeDraftSubmissionTransport(items: [Fixtures.versionItem], versions: ["l-en": ["v14"]])
        let (center, queue) = center([Fixtures.appPreviews()], transport: transport)
        await center.check(appID: Fixtures.app, versions: ["v14"])
        #expect(queue.changes[0].isBlocked)
        #expect(center.item(forVersion: "v14") == Fixtures.versionItem)
        #expect(center.item(forVersion: "v13") == nil)
        #expect(center.item(forVersion: nil) == nil)
    }

    @Test("Review & Push asks for each app in scope")
    func checksOfTheSheet() {
        let queue = ChangeQueue(changes: [Fixtures.artwork(), PushFixtures.price("BRA", app: "other")])
        let push = PushController(queue: queue, history: PushHistory(), transport: nil, secrets: InMemorySecretStore())
        let review = ReviewPushViewModel(queue: queue, push: push, selectedAppID: Fixtures.app, appName: { $0 })
        #expect(review.draftChecks == [DraftSubmissionCheck(appID: Fixtures.app, versions: [], owners: [.event("event")])])
        review.scope = .allApps
        #expect(review.draftChecks.count == 1, "Prices are never in a draft submission")
    }
}
