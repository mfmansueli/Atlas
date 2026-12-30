//
//  StoreVersionStoreTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// One place for every page's versions: whatever read them last is what
/// all of them show, per app and platform.
@MainActor
@Suite("StoreVersionStore")
struct StoreVersionStoreTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let appID = StoreVersionFixtures.appID

    private func release(_ number: String, _ state: String, id: String? = nil) -> ReleaseVersion {
        ReleaseVersion(id: id ?? "IOS-\(number)", versionString: number, platform: "IOS", state: state, timing: .manual)
    }

    @Test func nothingIsKnownBeforeARead() {
        let store = StoreVersionStore(queue: queue)
        #expect(store.context(for: appID) == nil)
        #expect(store.contexts(for: appID).isEmpty)
        #expect(!store.suggestionsWait(for: appID))
        store.startNextVersion(for: appID)
        #expect(queue.drafts.isEmpty)
    }

    @Test func everyPageSeesWhatAnyOfThemRead() {
        let store = StoreVersionStore(queue: queue)
        store.note(StoreVersionFixtures.pages(), for: appID)
        #expect(store.context(for: appID)?.stage == .writing)
        // App Information reads it in review a minute later.
        var content = StorePageContentFixtures.editable
        content.version = Fixtures.pages(.inReview).versions[0]
        content.versions = Fixtures.pages(.inReview).versions
        store.note(content, for: appID)
        #expect(store.context(for: appID)?.stage == .inReview)
        #expect(store.suggestionsWait(for: appID))
    }

    @Test func theReleaseCardMovesTheVersionOn() {
        let store = Fixtures.store([Fixtures.version("1.4", .prepareForSubmission), Fixtures.live], queue: queue)
        store.note(release("1.4", "WAITING_FOR_REVIEW"), for: appID)
        #expect(store.context(for: appID)?.stage == .waitingForApple)
        store.note(release("1.4", "PENDING_DEVELOPER_RELEASE"), for: appID)
        #expect(store.context(for: appID)?.canRelease == true)
        // Out: it's the live one, and 1.3 is gone.
        store.note(release("1.4", "READY_FOR_DISTRIBUTION"), for: appID)
        let context = store.context(for: appID)
        #expect(context?.liveNumber == "1.4")
        #expect(context?.stage == .notStarted)
        #expect(context?.nextNumber == "1.5")
        #expect(store.versions(for: appID).map(\.versionString) == ["1.4"])
    }

    /// The release card saw a version nobody had read yet.
    @Test func theReleaseCardCanBringANewVersion() {
        let store = Fixtures.store(queue: queue)
        store.note(release("1.4", "PREPARE_FOR_SUBMISSION"), for: appID)
        #expect(store.context(for: appID)?.next.apple?.versionString == "1.4")
        #expect(store.context(for: appID)?.isFirstVersion == false)
    }

    /// The app info's state goes with the versions it was read with.
    @Test func theAppInfosStateLastsWhileTheVersionsDo() {
        let store = StoreVersionStore(queue: queue)
        let versions = [Fixtures.version("1.4", .prepareForSubmission), Fixtures.live]
        store.note(versions: versions, appInfoState: .waitingForReview, for: appID)
        store.note(versions: versions, for: appID)
        #expect(store.context(for: appID)?.canEditAppInfo == false)
        store.note(versions: [Fixtures.version("1.4", .developerRejected), Fixtures.live], for: appID)
        #expect(store.context(for: appID)?.canEditAppInfo == true)
    }

    // MARK: - Two platforms

    @Test func platformsAreKeptApart() throws {
        let versions = [
            Fixtures.version("2.1", .readyForDistribution, platform: "MAC_OS"), Fixtures.version("1.4", .inReview), Fixtures.live,
        ]
        let store = Fixtures.store(versions, queue: queue)
        #expect(store.contexts(for: appID).map(\.platform) == ["IOS", "MAC_OS"])
        // Pages open on iOS.
        #expect(store.context(for: appID)?.platform == "IOS")

        store.startNextVersion(for: appID, platform: "MAC_OS")
        #expect(store.context(for: appID, platform: "MAC_OS")?.stage == .writing)
        #expect(store.context(for: appID, platform: "MAC_OS")?.nextNumber == "2.2")
        #expect(store.context(for: appID, platform: "IOS")?.stage == .inReview)

        let draft = try #require(queue.draft(for: appID, platform: "MAC_OS"))
        #expect(draft.showsPlatform)
        #expect(queue.draft(for: appID, platform: "IOS") == nil)
        // iOS's is App Store Connect's, so nothing starts there.
        store.startNextVersion(for: appID, platform: "IOS")
        #expect(queue.drafts.count == 1)
    }

    // MARK: - Suggestions

    @Test func suggestionsForTheVersionWaitWhileAppleHasIt() {
        let suggestions = FieldSuggestionStore()
        let store = Fixtures.store([Fixtures.version("1.4", .waitingForReview), Fixtures.live], queue: queue)
        suggestions.follow(store)
        let text = SuggestionTarget.storePage(.englishUS, .subtitle)
        let notes = SuggestionTarget(.appInformation(.appReview), field: "notes")
        for target in [text, notes] {
            _ = suggestions.add(appID: appID, target: target, value: "New", reason: "Why.", source: .assistant(client: "Claude Code"))
        }
        // App Review's notes can change at any time.
        #expect(suggestions.toReview(for: appID).map(\.target) == [notes])
        #expect(suggestions.waiting(for: appID).map(\.target) == [text])
        #expect(suggestions.shown(for: text, appID: appID, currentValue: "Old") == nil)

        // Taken back: they're there again.
        store.note(versions: [Fixtures.version("1.4", .developerRejected), Fixtures.live], for: appID)
        #expect(suggestions.toReview(for: appID).count == 2)
        #expect(suggestions.waiting(for: appID).isEmpty)
        #expect(suggestions.shown(for: text, appID: appID, currentValue: "Old")?.value == "New")
    }

    @Test func anotherAppsSuggestionsDontWait() {
        let suggestions = FieldSuggestionStore()
        let store = Fixtures.store([Fixtures.version("1.4", .inReview), Fixtures.live], queue: queue)
        suggestions.follow(store)
        #expect(store.suggestionsWait(for: appID))
        _ = suggestions.add(
            appID: "app2", target: .storePage(.englishUS, .subtitle), value: "New", reason: "Why.", source: .assistant(client: "Claude Code")
        )
        #expect(suggestions.toReview(for: "app2").count == 1)
    }
}
