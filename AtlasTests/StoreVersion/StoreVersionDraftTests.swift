//
//  StoreVersionDraftTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The next version started on this Mac: nothing in Review & Push until
/// something is written for it, its number, and giving it up.
@MainActor
@Suite("Next version started here")
struct StoreVersionDraftTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let appID = StoreVersionFixtures.appID
    private let creationID = "appStoreVersion.app1.IOS"

    private func started() throws -> (store: StoreVersionStore, draft: StoreVersionDraft) {
        let store = Fixtures.store(queue: queue)
        store.startNextVersion(for: appID)
        return try (store, #require(queue.draft(for: appID, platform: "IOS")))
    }

    // MARK: - Starting

    @Test func startingItQueuesNothing() throws {
        let (store, draft) = try started()
        #expect(queue.changes.isEmpty)
        #expect(draft.version == NewAppVersion(versionString: "1.4", platform: "IOS"))
        #expect(!draft.isRequested)
        #expect(!draft.isCreated)
        #expect(store.context(for: appID)?.stage == .writing)
        // Again: it stays the same one.
        store.startNextVersion(for: appID)
        #expect(queue.drafts == [draft])
    }

    @Test func itsNotStartedWhileAppStoreConnectHasOne() {
        let store = Fixtures.store([Fixtures.version("1.4", .inReview), Fixtures.live], queue: queue)
        store.startNextVersion(for: appID)
        #expect(queue.drafts.isEmpty)
    }

    // MARK: - Create version 1.4 in the queue

    @Test func itsCreationComesWithTheFirstTextAndGoesWithTheLast() throws {
        let (_, draft) = try started()
        let subtitle = Fixtures.text("Reflect every week", for: draft.queuedVersion)
        let keywords = Fixtures.text("diary,mood", .keywords, for: draft.queuedVersion)
        queue.upsert(subtitle)
        // Before the text, so the push makes the version first.
        #expect(queue.changes.map(\.id) == [creationID, subtitle.id])
        #expect(queue.changes.first?.title == "Version 1.4")
        #expect(queue.changes.first?.source == .you)

        queue.upsert(keywords)
        #expect(queue.changes.count == 3)
        queue.discard(id: subtitle.id)
        #expect(queue.changes.map(\.id) == [creationID, keywords.id])
        queue.discard(id: keywords.id)
        #expect(queue.changes.isEmpty)
        // Emptied, not given up.
        #expect(queue.drafts == [draft])
    }

    @Test func oneAskedForByNameStaysWithNothingInIt() {
        let builder = NewAppVersionChangeBuilder(appID: appID)
        let version = NewAppVersion(versionString: "1.4", platform: "IOS")
        queue.upsert(builder.change(for: version, showsPlatform: false, source: Fixtures.client, reason: "Weekly reviews."))
        #expect(queue.changes.map(\.id) == [creationID])
        #expect(queue.drafts.first?.isRequested == true)
        #expect(queue.drafts.first?.source == Fixtures.client)
        #expect(queue.drafts.first?.reason == "Weekly reviews.")

        let text = Fixtures.text("Reflect every week", for: QueuedAppVersion(appID: appID, version: version))
        queue.upsert(text)
        queue.discard(id: text.id)
        #expect(queue.changes.map(\.id) == [creationID])
    }

    /// Discard on the version's own row.
    @Test func discardingItsCreationGivesItUp() throws {
        let (store, draft) = try started()
        queue.upsert(Fixtures.text("Reflect every week", for: draft.queuedVersion))
        queue.discard(id: creationID)
        #expect(queue.changes.isEmpty)
        #expect(queue.drafts.isEmpty)
        #expect(store.context(for: appID)?.stage == .notStarted)
    }

    /// Undo of a discard puts the rows back as they were: a version that was
    /// only there for its texts still leaves with the last one.
    @Test func puttingADiscardedOneBackDoesntAskForItByName() throws {
        let (_, draft) = try started()
        let subtitle = Fixtures.text("Reflect every week", for: draft.queuedVersion)
        queue.upsert(subtitle)
        let before = queue.changes
        queue.discard(id: creationID)
        #expect(queue.changes.isEmpty)
        #expect(queue.drafts.isEmpty)

        queue.upsert(contentsOf: before)
        #expect(queue.changes.map(\.id) == [creationID, subtitle.id])
        #expect(queue.drafts.first?.isRequested == false)
        queue.discard(id: subtitle.id)
        #expect(queue.changes.isEmpty)
    }

    /// And one that was asked for stays asked for.
    @Test func puttingBackOneAskedForByNameKeepsItsRequest() {
        let builder = NewAppVersionChangeBuilder(appID: appID)
        queue.upsert(builder.change(for: NewAppVersion(versionString: "1.5", platform: "IOS"), showsPlatform: false))
        let before = queue.changes
        queue.discard(id: creationID)
        queue.upsert(contentsOf: before)
        #expect(queue.drafts.first?.isRequested == true)
        #expect(queue.changes == before)
    }

    @Test func givingItUpTakesOnlyWhatWasWrittenForIt() throws {
        let (store, draft) = try started()
        queue.upsert(contentsOf: [Fixtures.text("Reflect every week", for: draft.queuedVersion), PushFixtures.listing("other", app: "app2")])
        store.discardNextVersion(for: appID)
        #expect(queue.changes.map(\.appID) == ["app2"])
        #expect(queue.drafts.isEmpty)
    }

    // MARK: - Writing before it's started

    @Test func theFirstChangeForItStartsIt() throws {
        let store = Fixtures.store(queue: queue)
        let version = try #require(store.context(for: appID)?.next.local)
        let live = StorePageContentFixtures.liveOnly
        let content = version.storePageContent(from: live)
        var listing = content.listing()
        listing.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        let builder = ListingChangeBuilder(appID: appID, ids: content.ids, versionString: version.versionString)
        queue.upsert(contentsOf: builder.changes(for: listing), waitingFor: version)
        #expect(queue.changes.map(\.id) == [creationID, builder.changeID(for: ListingFieldKey(.englishUS, .subtitle))])
        #expect(store.context(for: appID)?.stage == .writing)
        #expect(queue.drafts.first?.isRequested == false)
    }

    // MARK: - Its number

    @Test func anotherNumberKeepsTheTexts() throws {
        let (store, draft) = try started()
        let mine = Fixtures.text("Reflect every week", for: draft.queuedVersion)
        let theirs = Fixtures.text("diary,mood", .keywords, for: draft.queuedVersion, source: Fixtures.client)
        queue.upsert(contentsOf: [mine, theirs])

        #expect(store.changeNextNumber(for: appID, to: "2.0") == nil)
        #expect(store.context(for: appID)?.nextNumber == "2.0")
        #expect(queue.changes.first?.title == "Version 2.0")
        #expect(queue.changes.first?.creation?.title == "Create version 2.0")
        let texts = queue.changes.dropFirst()
        #expect(texts.map(\.newValue) == ["Reflect every week", "diary,mood"])
        #expect(texts.map(\.source) == [.you, Fixtures.client])
        #expect(texts.map(\.createdAt) == [mine.createdAt, theirs.createdAt])
        #expect(texts.allSatisfy { $0.creation?.title == "Create version 2.0" })
        let named = texts.flatMap(\.requests).flatMap { QueuedVersionPlaceholder.all(in: $0) }
        #expect(!named.isEmpty)
        #expect(named.allSatisfy { $0.versionString == "2.0" })
        // What knew the change by its old id still finds it.
        #expect(queue.currentID(of: mine.id) == texts.first?.id)

        // And back, without going around in circles.
        #expect(store.changeNextNumber(for: appID, to: "1.4") == nil)
        #expect(queue.changes.contains { $0.id == mine.id })
        #expect(queue.currentID(of: mine.id) == mine.id)
    }

    @Test func aNumberAppStoreConnectWouldRefuseChangesNothing() throws {
        let (store, draft) = try started()
        #expect(store.changeNextNumber(for: appID, to: "1.3") == .notHigher(latest: "1.3"))
        #expect(store.changeNextNumber(for: appID, to: "1.4 beta") == .malformed)
        #expect(queue.drafts == [draft])
        #expect(store.context(for: appID)?.nextNumber == "1.4")
    }

    /// Changing it is a reason to start it, and still queues nothing.
    @Test func pickingANumberStartsIt() {
        let store = Fixtures.store(queue: queue)
        #expect(store.changeNextNumber(for: appID, to: "2.0") == nil)
        #expect(store.context(for: appID)?.stage == .writing)
        #expect(store.context(for: appID)?.nextNumber == "2.0")
        #expect(queue.changes.isEmpty)
    }

    // MARK: - An assistant's version

    @Test func rejectingAnAssistantsVersionKeepsItForWhatThePersonWrote() {
        let version = NewAppVersion(versionString: "1.4", platform: "IOS")
        let mine = Fixtures.text("Reflect every week", for: QueuedAppVersion(appID: appID, version: version))
        let theirs = Fixtures.text("diary,mood", .keywords, for: QueuedAppVersion(appID: appID, version: version), source: Fixtures.client)
        queue.upsert(contentsOf: [
            NewAppVersionChangeBuilder(appID: appID).change(for: version, showsPlatform: false, source: Fixtures.client), mine, theirs,
        ])
        queue.rejectAll(fromAssistant: "Claude Code")
        #expect(queue.changes.map(\.id) == [creationID, mine.id])
        // Nobody asked for the version itself any more.
        #expect(queue.changes.first?.source == .you)
        #expect(queue.drafts.first?.isRequested == false)
        queue.discard(id: mine.id)
        #expect(queue.changes.isEmpty)
    }
}
