//
//  StoreVersionHandOverTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What's written on this Mac moves to App Store Connect's next version
/// once there's one: made there by hand, or by Atlas's own push with some
/// texts left behind.
@MainActor
@Suite("Moving onto App Store Connect's version")
struct StoreVersionHandOverTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let store: StoreVersionStore
    private let appID = StoreVersionFixtures.appID
    private let creationID = "appStoreVersion.app1.IOS"

    init() {
        store = StoreVersionStore(queue: queue)
        store.note(StoreVersionFixtures.livePages, for: appID)
    }

    /// 1.10 started here, with a subtitle from Claude Code and the
    /// person's What's New.
    private func write() throws -> (subtitle: PendingChange, whatsNew: PendingChange) {
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        let subtitle = Fixtures.text("Reflect every week", for: version, source: Fixtures.client)
        let whatsNew = Fixtures.text("Weekly reviews.", .whatsNew, in: .german, for: version)
        queue.upsert(contentsOf: [subtitle, whatsNew])
        #expect(queue.changes.count == 3)
        return (subtitle, whatsNew)
    }

    @Test func aVersionMadeInAppStoreConnectTakesTheTexts() throws {
        let written = try write()
        store.note(StoreVersionFixtures.pages(), for: appID)

        #expect(store.context(for: appID)?.next.apple?.versionString == "2.0")
        #expect(queue.drafts.isEmpty)
        #expect(queue.changes.map(\.id) == [
            StorePageContentFixtures.changeID(.englishUS, .subtitle), StorePageContentFixtures.changeID(.german, .whatsNew),
        ])
        let subtitle = queue.changes[0]
        #expect(subtitle.newValue == "Reflect every week")
        #expect(subtitle.source == Fixtures.client)
        #expect(subtitle.createdAt == written.subtitle.createdAt)
        #expect(subtitle.requests.first?.path == "/v1/appInfoLocalizations/il-en")
        #expect(subtitle.dependsOn == nil)
        #expect(subtitle.creation == nil)
        // There's something to compare with and to go back to again.
        #expect(subtitle.oldValue == "Private notes, gentle prompts")
        #expect(subtitle.conflictCheck?.expected == "Private notes, gentle prompts")
        #expect(!subtitle.restoreRequests.isEmpty)
        let whatsNew = queue.changes[1]
        #expect(whatsNew.requests.first?.path == "/v1/appStoreVersionLocalizations/vl-de")
        #expect(whatsNew.group == "Store Page · Version 2.0")
        #expect(whatsNew.source == .you)
        #expect(queue.currentID(of: written.subtitle.id) == subtitle.id)
    }

    @Test func aTextItAlreadyHasDropsOut() throws {
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        // The fixture's 2.0 has the same What's New as 1.9, which is empty here.
        let text = try #require(StorePageFixtures.englishTexts[.whatsNew])
        queue.upsert(Fixtures.text(text, .whatsNew, for: version))
        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(queue.changes.isEmpty)
        #expect(queue.drafts.isEmpty)
    }

    /// The push made 1.10 and one text failed: the version isn't created
    /// twice, and the text goes to it on the next read.
    @Test func atlassOwnPushLeavesTheRestForItsVersion() throws {
        let written = try write()
        queue.remove(pushed: creationID)
        #expect(queue.changes.map(\.id) == [written.subtitle.id, written.whatsNew.id])
        #expect(queue.draft(for: appID, platform: "IOS")?.isCreated == true)
        queue.remove(pushed: written.subtitle.id)
        #expect(queue.changes.map(\.id) == [written.whatsNew.id])

        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(queue.changes.map(\.id) == [StorePageContentFixtures.changeID(.german, .whatsNew)])
        #expect(queue.changes.first?.newValue == "Weekly reviews.")
        #expect(queue.drafts.isEmpty)
    }

    /// The push made it, but App Store Connect doesn't list it: it was
    /// deleted there, so it's made again.
    @Test func aVersionThatIsGoneIsCreatedAgain() throws {
        let written = try write()
        queue.remove(pushed: creationID)
        store.note(StoreVersionFixtures.livePages, for: appID)
        #expect(queue.changes.map(\.id) == [creationID, written.subtitle.id, written.whatsNew.id])
        #expect(queue.draft(for: appID, platform: "IOS")?.isCreated == false)
    }

    @Test func nothingMovesDuringAPush() throws {
        let written = try write()
        queue.isPushing = true
        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(queue.changes.map(\.id) == [creationID, written.subtitle.id, written.whatsNew.id])
        queue.isPushing = false
        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(queue.changes.count == 2)
        #expect(queue.changes.allSatisfy { $0.dependsOn == nil })
    }

    /// Apple is reviewing 2.0: it takes nothing now, so what's written here
    /// waits, kept out of a push, until it can change.
    @Test func whileAppleHasItTheTextsWait() throws {
        _ = try write()
        store.note(StoreVersionFixtures.pages(.inReview), for: appID)
        #expect(queue.changes.map(\.newValue) == ["Reflect every week", "Weekly reviews."])
        #expect(queue.changes.allSatisfy { $0.blockedReason == "Apple has version 2.0. This goes out once it can change again." })

        store.note(StoreVersionFixtures.pages(.developerRejected), for: appID)
        #expect(queue.changes.map(\.id) == [
            StorePageContentFixtures.changeID(.englishUS, .subtitle), StorePageContentFixtures.changeID(.german, .whatsNew),
        ])
        #expect(queue.changes.allSatisfy { $0.blockedReason == nil })
    }

    /// 1.10 went out from somewhere else before anything here was pushed:
    /// what's written is for the version after it.
    @Test func aNumberThatIsOutGetsTheNext() throws {
        _ = try write()
        var pages = StoreVersionFixtures.livePages
        let out = StorePageVersion(id: "v110", listingVersion: ListingVersion("1.10", state: .readyForDistribution), platform: "IOS")
        pages.versions = [out]
        pages.live?.versions = [out]
        pages.live?.version = out
        store.note(pages, for: appID)
        #expect(store.context(for: appID)?.nextNumber == "1.11")
        #expect(queue.changes.first?.title == "Version 1.11")
        #expect(queue.changes.dropFirst().map(\.newValue) == ["Reflect every week", "Weekly reviews."])
    }

    /// Texts queued for 2.0 that went out before they were pushed: Apple
    /// takes them only in the next version. Promotional Text stays.
    @Test func textsForAVersionThatIsOutGoToTheNext() throws {
        let live = StorePageContentFixtures.liveOnly
        let builder = ListingChangeBuilder(appID: appID, ids: live.ids, versionString: "1.9")
        var listing = StorePageContentFixtures.editable.listing()
        listing.edit(.keywords, in: .englishUS, to: "diary,mood")
        listing.edit(.promotionalText, in: .englishUS, to: "New today.")
        queue.upsert(contentsOf: builder.changes(for: listing))

        store.note(StoreVersionFixtures.livePages, for: appID)
        let promotional = try #require(queue.changes.first { $0.newValue == "New today." })
        #expect(promotional.requests.first?.path == "/v1/appStoreVersionLocalizations/vl19-en")
        #expect(promotional.dependsOn == nil)
        let keywords = try #require(queue.changes.first { $0.newValue == "diary,mood" })
        #expect(keywords.dependsOn == creationID)
        #expect(queue.changes.contains { $0.id == creationID })
        #expect(store.context(for: appID)?.stage == .writing)
    }
}
