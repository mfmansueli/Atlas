//
//  StoreVersionLockRulesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Changes queued for App Store Connect's own version wait, with the
/// reason, once it goes to Apple, and go out again when it comes back.
@MainActor
@Suite("Changes for a version Apple has")
struct StoreVersionLockRulesTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let store: StoreVersionStore
    private let appID = StoreVersionFixtures.appID
    private let reason = "Apple has version 2.0. This goes out once it can change again."

    init() {
        store = StoreVersionStore(queue: queue)
        store.note(StoreVersionFixtures.pages(), for: appID)
    }

    private func queueTexts() {
        let content = StorePageContentFixtures.editable
        var listing = content.listing()
        listing.edit(.keywords, in: .englishUS, to: "diary,mood")
        listing.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        queue.upsert(contentsOf: ListingChangeBuilder(appID: appID, ids: content.ids, versionString: "2.0").changes(for: listing))
    }

    private func information(_ key: String) -> PendingChange {
        PendingChange(
            id: AppInformationChangeBuilder.idPrefix(appID: appID) + key, appID: appID, section: .appInformation, group: "App Information",
            title: key, oldValue: "a", newValue: "b", requests: [PushRequest(method: .patch, path: "/v1/x")]
        )
    }

    @Test func itsTextsWaitUntilItCanChange() {
        queueTexts()
        #expect(queue.changes.count == 2)
        #expect(queue.changes.allSatisfy { !$0.isBlocked })
        store.note(Fixtures.pages(.waitingForReview), for: appID)
        #expect(queue.changes.map(\.blockedReason) == [reason, reason])
        store.note(Fixtures.pages(.developerRejected), for: appID)
        #expect(queue.changes.allSatisfy { $0.blockedReason == nil })
    }

    /// Apple takes these at any time.
    @Test func promotionalTextOnTheAppStoreCopyrightAndReviewNotesGo() {
        let live = StorePageContentFixtures.live
        var listing = live.listing()
        listing.edit(.promotionalText, in: .englishUS, to: "New today.")
        queue.upsert(contentsOf: ListingChangeBuilder(appID: appID, ids: live.ids, versionString: "1.9").changes(for: listing))
        queue.upsert(contentsOf: [information("general.v2.copyright"), information("appReview.review-2.notes")])
        store.note(Fixtures.pages(.inReview), for: appID)
        #expect(queue.changes.count == 3)
        #expect(queue.changes.allSatisfy { $0.blockedReason == nil })
    }

    /// The User Privacy Choices URL and the Apple TV Privacy Policy are the
    /// app information's, which waits while Apple has it.
    @Test(arguments: ["choices", "tvPolicy"]) func appPrivacysTextsPerLanguageWait(_ field: String) {
        queue.upsert(contentsOf: [information("appPrivacy.\(field).en-US")])
        store.note(Fixtures.pages(), for: appID)
        #expect(queue.changes.first?.blockedReason == nil)
        store.note(Fixtures.pages(.inReview), for: appID)
        #expect(queue.changes.first?.blockedReason != nil)
    }

    @Test func aTextWithItsOwnProblemKeepsIt() {
        queueTexts()
        queue.updateDrafts { _, changes in changes[0].blockedReason = "Over the limit." }
        store.note(Fixtures.pages(.inReview), for: appID)
        #expect(queue.changes.map(\.blockedReason) == ["Over the limit.", reason])
        store.note(Fixtures.pages(), for: appID)
        #expect(queue.changes.map(\.blockedReason) == ["Over the limit.", nil])
    }

    @Test func nothingChangesDuringAPush() {
        queueTexts()
        queue.isPushing = true
        store.note(Fixtures.pages(.inReview), for: appID)
        #expect(queue.changes.allSatisfy { $0.blockedReason == nil })
    }
}
