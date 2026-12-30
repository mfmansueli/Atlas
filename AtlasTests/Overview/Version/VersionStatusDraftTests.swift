//
//  VersionStatusDraftTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §20: the sidebar's version card while the next version is only
/// in Atlas. With something written it's the one to show, without Submit…;
/// a version Apple has, or one still rolling out, keeps the card.
@MainActor
@Suite("Sidebar version card, a version only in Atlas")
struct VersionStatusDraftTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let releases = ReleaseStore()
    private let appID = StoreVersionFixtures.appID

    private func status(_ number: String, _ state: String, phased: PhasedRelease? = nil) -> ReleaseStatus {
        var status = ReleaseStatus(
            version: ReleaseVersion(id: "IOS-\(number)", versionString: number, platform: "IOS", state: state, timing: .manual)
        )
        status.phased = phased
        return status
    }

    private func summary(_ versions: StoreVersionStore) -> VersionStatusSummary? {
        releases.summary(for: appID, model: nil, storePage: nil, versions: versions)
    }

    @Test func nothingWrittenKeepsTheVersionPeopleSee() {
        let versions = Fixtures.store(queue: queue)
        releases.note(status("1.3", "READY_FOR_DISTRIBUTION"), for: appID)
        #expect(summary(versions)?.accessibilityText == "Version 1.3, On the App Store")
        // Started, and still nothing written.
        versions.startNextVersion(for: appID)
        #expect(versions.context(for: appID)?.stage == .writing)
        #expect(versions.writtenDraft(for: appID) == nil)
        #expect(summary(versions)?.versionString == "1.3")
    }

    @Test func itsFirstTextShowsItWithoutSubmit() throws {
        let versions = Fixtures.store(queue: queue)
        releases.note(status("1.3", "READY_FOR_DISTRIBUTION"), for: appID)
        versions.startNextVersion(for: appID)
        let next = try #require(versions.context(for: appID)?.next.local)
        queue.upsert(contentsOf: [Fixtures.text("Private diary", for: next)], waitingFor: next)
        let card = try #require(summary(versions))
        #expect(card.accessibilityText == "Version 1.4, Not submitted yet")
        #expect(card.action == nil)
        #expect(card.tone == .neutral)
        queue.discardDraft(for: appID, platform: "IOS")
        #expect(summary(versions)?.versionString == "1.3")
    }

    @Test func imagesAndAVersionAskedForCountToo() throws {
        let versions = Fixtures.store(queue: queue)
        versions.startNextVersion(for: appID)
        let next = try #require(versions.context(for: appID)?.next.local)
        queue.imagesWait(for: next)
        #expect(versions.writtenDraft(for: appID)?.hasImages == true)
        queue.imagesLeft(for: appID)
        #expect(versions.writtenDraft(for: appID) == nil)
        queue.discardDraft(for: appID, platform: "IOS")
        queue.startDraft(StoreVersionDraft(appID: appID, version: NewAppVersion(versionString: "2.0", platform: "IOS"), isRequested: true))
        #expect(summary(versions)?.title == "Version 2.0")
    }

    /// 1.3 still rolls out while 1.4 is written: that's what can need the
    /// person today.
    @Test func aVersionStillRollingOutKeepsTheCard() throws {
        let versions = Fixtures.store(queue: queue)
        versions.startNextVersion(for: appID)
        try queue.imagesWait(for: #require(versions.context(for: appID)?.next.local))
        #expect(versions.writtenDraft(for: appID) != nil)
        let rolling = PhasedRelease(id: "p", state: .active, day: 3)
        releases.note(status("1.3", "READY_FOR_DISTRIBUTION", phased: rolling), for: appID)
        #expect(summary(versions)?.versionString == "1.3")
    }

    @Test func appStoreConnectsOwnNextVersionWins() {
        let versions = Fixtures.store([Fixtures.version("1.4", .prepareForSubmission), Fixtures.live], queue: queue)
        #expect(versions.writtenDraft(for: appID) == nil)
    }
}
