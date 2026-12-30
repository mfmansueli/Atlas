//
//  ScreenshotsVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Screenshots go with the next version: which one the page edits, what
/// starts it, and what it shows while Apple has it.
@MainActor
@Suite("Screenshots and the version")
struct ScreenshotsVersionTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let app = ScreenshotsTestFixtures.app

    init() {
        versions = StoreVersionStore(queue: queue)
    }

    private func model(
        _ read: [StorePageVersion], document: ScreenshotsDocument = ScreenshotsSampleDocuments.standard
    ) async -> ScreenshotsViewModel {
        versions.note(versions: read, for: app.id)
        let model = ScreenshotsViewModel(
            app: app, services: FakeScreenshotsServices(document: document, live: ScreenshotsSampleDocuments.live),
            context: ScreenshotsContext(primaryLocale: .englishUS, version: ScreenshotsTestFixtures.editableVersion), versions: versions
        )
        await model.load()
        model.renderQueue.cancel()
        return model
    }

    // MARK: - Which version

    @Test func theSentenceNamesTheVersionEditedAndTheOnePeopleSee() async {
        let model = await model([Fixtures.version("1.4", .prepareForSubmission), Fixtures.live])
        #expect(model.canEditShots)
        #expect(model.versionSentence == "You’re editing 1.4. People see 1.3 until it’s out.")
        #expect(model.waitingSuggestionCount == 0)
    }

    /// Nothing after 1.3 yet: the page writes 1.4 all the same.
    @Test func aLiveVersionIsntTheEndOfThePage() async {
        let model = await model([Fixtures.live])
        #expect(model.canEditShots)
        #expect(!model.showsSentShots)
        #expect(model.unchangedTitle == "On the App Store")
        #expect(model.versionSentence == "You’re editing 1.4. People see 1.3 until it’s out.")
        #expect(queue.drafts.isEmpty)
    }

    @Test func whileAppleHasItEverythingReadsSentAndWaits() async throws {
        let model = await model([Fixtures.version("1.4", .inReview), Fixtures.live])
        #expect(!model.canEditShots)
        #expect(model.showsSentShots)
        #expect(!model.canEditCaptions)
        let captions = try #require(model.document?.openProposedCaptions.count)
        #expect(captions > 0)
        #expect(model.waitingSuggestionCount >= captions)
        #expect(model.unchangedTitle == "Sent")
        #expect(model.groups.first?.rows.first { $0.isPrimary }?.summary.text == "Sent")
        // Failing renders go nowhere now: the version's bar is the one banner.
        #expect(model.banner == nil)

        versions.note(versions: [Fixtures.version("1.4", .developerRejected), Fixtures.live], for: app.id)
        #expect(model.canEditShots)
        #expect(model.canEditCaptions)
        #expect(model.waitingSuggestionCount == 0)
        #expect(model.unchangedTitle == "In 1.4")
        #expect(model.banner != nil)
    }

    /// Screenshots made for the next version while Apple has this one: the
    /// cards say what it was sent, the bar counts the new ones, and they're
    /// back on the cards once a version can take them.
    @Test func newScreenshotsWaitBesideWhatWasSent() async throws {
        let model = await model([Fixtures.version("1.4", .inReview), Fixtures.live])
        let sent = model.stripLanguages
        #expect(sent.allSatisfy { $0.notPushed == 0 && $0.place == .sent })
        let waiting = model.waitingShotCount
        #expect(waiting > 0)
        // One Apple has a set of, and one it has none of.
        let german = try #require(sent.first { $0.locale.code == "de-DE" })
        #expect(!german.usesPrimary)
        let arabic = try #require(sent.first { $0.locale.code == "ar-SA" })
        #expect(arabic.usesPrimary)
        #expect(model.pageStatus(of: german.locale) != "\(waiting) not pushed")

        versions.note(versions: [Fixtures.version("1.4", .developerRejected), Fixtures.live], for: app.id)
        #expect(model.waitingShotCount == 0)
        #expect(model.stripLanguages.reduce(0) { $0 + $1.notPushed } == waiting)
    }

    /// In a draft submission nothing was sent yet, and still no image goes.
    @Test func aDraftSubmissionTakesNoScreenshots() async {
        let model = await model([Fixtures.version("1.4", .readyForReview), Fixtures.live])
        #expect(!model.canEditShots)
        #expect(!model.showsSentShots)
        #expect(model.shotsPlace == .inVersion("1.4"))
    }

    /// Header and search artwork has no version.
    @Test func headerAndSearchChangeWithoutAVersion() async {
        let model = await model([Fixtures.version("1.4", .inReview), Fixtures.live])
        model.viewState.kind = .headerAndSearch
        #expect(model.versionSentence == "Header and search artwork can change without a new version.")
    }

    /// Mac screenshots go on the macOS version, which has its own state.
    @Test func eachPlatformsScreenshotsFollowItsOwnVersion() async {
        let model = await model([
            Fixtures.version("1.4", .inReview), Fixtures.live, Fixtures.version("2.1", .prepareForSubmission, platform: "MAC_OS"),
        ])
        #expect(!model.canEditShots(on: .iPhone))
        #expect(!model.canEditShots(on: .iPad))
        #expect(model.canEditShots(on: .mac))
        #expect(model.versionContext(for: .mac)?.nextNumber == "2.1")
    }

    // MARK: - Starting it

    @Test func theFirstChangeStartsTheNextVersionAndUndoTakesItBack() async throws {
        let model = await model([Fixtures.live])
        let before = try #require(model.document)
        var changed = before
        changed.decideCaptions(Set(before.openProposedCaptions.map(\.id)), accept: true, date: .now)
        let started = await model.commit(changed)
        #expect(started == ["IOS"])
        #expect(queue.drafts.map(\.version.versionString) == ["1.4"])
        // Nothing is asked of App Store Connect.
        #expect(queue.changes.isEmpty)
        #expect(model.versionContext?.stage == .writing)

        await model.undo(to: before, started: started)
        #expect(queue.drafts.isEmpty)
        #expect(model.document == before)
    }

    @Test func savingTheSameDocumentStartsNothing() async throws {
        let model = await model([Fixtures.live])
        let started = try await model.commit(#require(model.document))
        #expect(started.isEmpty)
        #expect(queue.drafts.isEmpty)
    }

    /// A version started before, or with something else written for it,
    /// isn't Undo's to give up.
    @Test func undoKeepsAVersionThatHoldsSomethingElse() async throws {
        let model = await model([Fixtures.live])
        versions.startNextVersion(for: app.id)
        #expect(model.startNextVersion(for: .iPhone) == nil)
        model.undoNextVersions(started: [])
        #expect(queue.drafts.count == 1)

        let draft = try #require(queue.drafts.first)
        queue.upsert(Fixtures.text("Reflect every week", for: draft.queuedVersion))
        model.undoNextVersions(started: ["IOS"])
        #expect(queue.drafts.count == 1)
    }

    @Test func anotherVersionIsntStartedWhileAppleHasOne() async {
        let model = await model([Fixtures.version("1.4", .inReview), Fixtures.live])
        #expect(model.startNextVersion(for: .iPhone) == nil)
        #expect(queue.drafts.isEmpty)
    }
}
#endif
