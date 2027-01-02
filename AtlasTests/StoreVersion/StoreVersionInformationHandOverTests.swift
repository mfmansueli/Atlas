//
//  StoreVersionInformationHandOverTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// App Information's changes for a version started here move to App Store
/// Connect's too, once App Information has read its IDs.
@MainActor
@Suite("Moving App Information onto App Store Connect's version")
struct StoreVersionInformationHandOverTests {
    private let queue = ChangeQueue()
    private let store: StoreVersionStore
    private let appID = StoreVersionFixtures.appID
    private let creationID = "appStoreVersion.app1.IOS"

    init() {
        store = StoreVersionStore(queue: queue)
        store.note(StoreVersionFixtures.livePages, for: appID)
    }

    /// 2.0 in `state` as App Information reads it, with its App Review
    /// details' ID.
    private func content(_ state: ListingVersionState = .prepareForSubmission) -> AppInformationContent {
        let pages = StoreVersionFixtures.pages(state)
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.versions = pages.versions
        content.version = pages.versions[0]
        content.appInfoState = nil
        // As App Store Connect makes a version; the sample's goes out by hand.
        content.general.release = .afterApproval
        content.ids = AppInformationResourceIDs(appID: appID, appInfoID: "info", versionID: "v2", reviewDetailID: "review-2")
        return content
    }

    /// App Review notes for the version started here, queued as App
    /// Information does.
    private func writeNotes() throws -> PendingChange {
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        let id = AppInformationChangeBuilder.idPrefix(appID: appID) + "appReview.\(version.versionToken).notes"
        let change = version.tie(PendingChange(
            id: id, appID: appID, section: .appInformation, group: "App Information · App Review", title: "Notes",
            oldValue: "", newValue: "Sign in as demo.",
            requests: [PushRequest(method: .patch, path: "/v1/appStoreReviewDetails/\(version.reviewDetailToken)", body: nil)]
        ))
        queue.upsert(change)
        return change
    }

    @Test func notesGoToTheVersionsAppReviewDetails() throws {
        let notes = try writeNotes()
        #expect(queue.changes.map(\.id) == [creationID, notes.id])
        // The Store Page doesn't read the details' ID, so they go on
        // waiting; nothing creates the version any more.
        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(queue.changes.count == 1)
        #expect(queue.changes.first?.dependsOn == creationID)

        store.note(content(), for: appID)
        let moved = try #require(queue.changes.first)
        #expect(queue.changes.count == 1)
        #expect(moved.requests.first?.path == "/v1/appStoreReviewDetails/review-2")
        #expect(moved.newValue == "Sign in as demo.")
        #expect(moved.section == .appInformation)
        #expect(moved.group == "App Information · App Review")
        #expect(moved.dependsOn == nil)
        #expect(queue.drafts.isEmpty)
    }

    // MARK: - What someone typed there

    private typealias Key = AppInformationChangeBuilder.GeneralKey

    /// A value of the version started here, from the App Store version's,
    /// queued as App Information does.
    @discardableResult
    private func write(_ make: (AppInformationChangeBuilder, AppInformationContent) -> PendingChange?) throws -> PendingChange {
        store.startNextVersion(for: appID)
        let version = try #require(store.context(for: appID)?.next.local)
        let builder = AppInformationChangeBuilder(
            appID: appID,
            ids: AppInformationResourceIDs(
                appID: appID, appInfoID: version.appInfoToken, versionID: version.versionToken, reviewDetailID: version.reviewDetailToken
            ),
            versionString: version.versionString
        )
        let change = try version.tie(#require(make(builder, content())))
        queue.upsert(change)
        return change
    }

    private func writeCopyright(_ text: String = "© 2027 Northpier Studio") throws -> PendingChange {
        try write { $0.copyrightChange(from: $1.general.copyright, to: text) }
    }

    private func change(_ key: String) -> PendingChange? {
        queue.changes.first { $0.id == "appInformation.\(appID).\(key)" }
    }

    @Test func theyreCheckedAgainstTheVersionsOwnValues() throws {
        let written = try writeCopyright()
        try write { $0.releaseChange(from: ($1.general.release, nil), to: (.manual, nil)) }
        try write { builder, content in
            var review = content.review
            review.notes = "Sign in as demo."
            return builder.reviewFieldChange(.notes, from: content.review, to: review)
        }
        let read = content()
        store.note(read, for: appID)

        #expect(queue.changes.count == 3)
        #expect(!queue.changes.contains { $0.isBlocked || $0.dependsOn != nil || $0.restoreRequests.isEmpty })
        let copyright = try #require(change("general.v2.\(Key.copyright)"))
        #expect(copyright.oldValue == read.general.copyright)
        #expect(copyright.newValue == "© 2027 Northpier Studio")
        #expect(copyright.createdAt == written.createdAt)
        #expect(copyright.conflictCheck?.path == "/v1/appStoreVersions/v2?fields[appStoreVersions]=copyright")
        #expect(copyright.conflictCheck?.expected == read.general.copyright)
        #expect(copyright.restoreRequests.first?.path == "/v1/appStoreVersions/v2")
        let release = try #require(change("general.v2.\(Key.release)"))
        #expect(release.conflictCheck?.path == "/v1/appStoreVersions/v2?fields[appStoreVersions]=releaseType")
        #expect(release.conflictCheck?.expected == "AFTER_APPROVAL")
        let notes = try #require(change("appReview.v2.notes"))
        #expect(notes.conflictCheck?.path == "/v1/appStoreReviewDetails/review-2?fields[appStoreReviewDetails]=notes")
        #expect(notes.conflictCheck?.expected == read.review.notes)
    }

    /// Somebody filled the copyright in there: it's never written over
    /// without asking.
    @Test func aValueSomeoneTypedThereAsks() throws {
        let written = try writeCopyright()
        var theirs = content()
        theirs.general.copyright = "© 2026 Theirs"
        store.note(theirs, for: appID)

        let copyright = try #require(change("general.v2.\(Key.copyright)"))
        #expect(copyright.remoteConflict == RemoteConflict(remoteRawValue: "© 2026 Theirs", remoteDisplayValue: "© 2026 Theirs"))
        #expect(copyright.isBlocked)
        #expect(copyright.oldValue == written.oldValue, "What the person started from")
        #expect(copyright.newValue == "© 2027 Northpier Studio")

        queue.keepMine(id: copyright.id)
        let kept = try #require(change("general.v2.\(Key.copyright)"))
        #expect(!kept.isBlocked)
        #expect(kept.conflictCheck?.expected == "© 2026 Theirs", "Asked once")
        #expect(kept.oldValue == "© 2026 Theirs")
    }

    @Test func aValueItAlreadyHasDropsOut() throws {
        _ = try writeCopyright()
        var read = content()
        read.general.copyright = "© 2027 Northpier Studio"
        store.note(read, for: appID)
        #expect(queue.changes.isEmpty)
        #expect(queue.drafts.isEmpty)
    }

    /// Queued by an Atlas that gave them no check: they started from the
    /// value the row shows.
    @Test(arguments: [false, true])
    func anOlderChangeGetsItsCheck(isTheirs: Bool) throws {
        var written = try writeCopyright()
        written.conflictCheck = nil
        queue.upsert(written)
        var read = content()
        if isTheirs { read.general.copyright = "© 2026 Theirs" }
        store.note(read, for: appID)
        let copyright = try #require(change("general.v2.\(Key.copyright)"))
        #expect(copyright.isBlocked == isTheirs)
        #expect(copyright.conflictCheck?.expected == written.oldValue)
    }

    /// Both are released on a date: another date is another value.
    @Test func anotherReleaseDateAsks() throws {
        let live = Date(timeIntervalSince1970: 1_793_005_200)
        try write { builder, _ in builder.releaseChange(from: (.scheduled, live), to: (.manual, nil)) }
        var read = content()
        read.general.release = .scheduled
        read.general.earliestReleaseDate = live.addingTimeInterval(86400 * 30)
        store.note(read, for: appID)
        let release = try #require(change("general.v2.\(Key.release)"))
        #expect(release.remoteConflict?.remoteRawValue == "SCHEDULED")
        #expect(release.remoteConflict?.remoteDisplayValue != release.oldValue)
        #expect(release.newValue == "Manually")
    }

    /// The Store Page doesn't read them: they wait for App Information, or
    /// for the push, which checks them too.
    @Test func theStorePageLeavesThemWaiting() throws {
        let written = try writeCopyright()
        store.note(StoreVersionFixtures.pages(), for: appID)
        let waiting = try #require(queue.changes.first)
        #expect(queue.changes.count == 1)
        #expect(waiting.dependsOn == creationID)
        #expect(waiting.conflictCheck?.expected == written.oldValue)
    }

    @Test func whileAppleHasItTheyWait() throws {
        _ = try writeNotes()
        store.note(content(.waitingForReview), for: appID)
        #expect(queue.changes.count == 1)
        #expect(queue.changes.first?.blockedReason != nil)
        #expect(queue.drafts.count == 1)
    }

    /// Reading App Information is enough for every page to know.
    @Test func everyPageHearsOfTheVersion() {
        store.note(content(.inReview), for: appID)
        #expect(store.context(for: appID)?.stage == .inReview)
    }
}
#endif
