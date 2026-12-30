//
//  StoreVersionContextTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The table of what the Store Page opens on, one test per row, and what
/// each stage says about the two versions.
@MainActor
@Suite("Store version context")
struct StoreVersionContextTests {
    private typealias Fixtures = StoreVersionFixtures

    // MARK: - When / Opens on

    @Test func liveWithNothingStartedOpensOnTheAppStore() {
        let context = Fixtures.liveOnly()
        #expect(context.stage == .notStarted)
        #expect(context.openingTab == .live)
        #expect(context.showsTabs)
        #expect(!context.isNextStarted)
        #expect(context.liveNumber == "1.3")
        // The button's number, though nothing is kept of it.
        #expect(context.nextNumber == "1.4")
        #expect(context.next.apple == nil)
    }

    @Test func aStartedNextVersionOpensOnIt() {
        let here = Fixtures.liveOnly(isStarted: true)
        #expect(here.stage == .writing)
        #expect(here.openingTab == .next)
        #expect(here.canEditTexts)
        #expect(here.canChangeNumber)

        let there = Fixtures.context(.prepareForSubmission)
        #expect(there.stage == .writing)
        #expect(there.openingTab == .next)
        #expect(there.canEditTexts)
        #expect(!there.canChangeNumber)
    }

    @Test(arguments: [(ListingVersionState.waitingForReview, StoreVersionStage.waitingForApple), (.inReview, .inReview)])
    func whileAppleHasItItOpensToRead(state: ListingVersionState, stage: StoreVersionStage) {
        let context = Fixtures.context(state)
        #expect(context.stage == stage)
        #expect(context.openingTab == .next)
        #expect(!context.canEditTexts)
        #expect(context.canCancelSubmission)
        #expect(!context.canRelease)
        #expect(context.suggestionsWait)
    }

    @Test func approvedAndNotOutOpensToRead() {
        let mine = Fixtures.context(.pendingDeveloperRelease)
        #expect(mine.stage == .approvedWaitingForPerson)
        #expect(mine.openingTab == .next)
        #expect(mine.canRelease)
        #expect(!mine.canEditTexts)
        #expect(!mine.canCancelSubmission)
        #expect(mine.suggestionsWait)
    }

    @Test(arguments: [ListingVersionState.pendingAppleRelease, .processingForDistribution, .accepted])
    func approvedAndApplesToReleaseHasNoButton(state: ListingVersionState) {
        let context = Fixtures.context(state)
        #expect(context.stage == .approvedWaitingForApple)
        #expect(context.openingTab == .next)
        #expect(!context.canRelease)
        #expect(!context.canCancelSubmission)
        #expect(!context.canEditTexts)
    }

    @Test(arguments: [ListingVersionState.rejected, .metadataRejected])
    func aRejectedVersionOpensOnItToFix(state: ListingVersionState) {
        let context = Fixtures.context(state)
        #expect(context.stage == .rejected)
        #expect(context.openingTab == .next)
        #expect(context.canEditTexts)
        #expect(!context.suggestionsWait)
    }

    @Test func theFirstVersionEverHasNoTabs() {
        let first = Fixtures.version("1.0", .prepareForSubmission, isFirst: true)
        let context = StoreVersionContext(appID: Fixtures.appID, platform: "IOS", versions: [first])
        #expect(context.isFirstVersion)
        #expect(!context.showsTabs)
        #expect(context.openingTab == .next)
        #expect(context.stage == .writing)
        #expect(context.liveNumber == nil)
        #expect(context.nextNumber == "1.0")
        // It goes through the same stages.
        let waiting = StoreVersionContext(
            appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.version("1.0", .waitingForReview, isFirst: true)]
        )
        #expect(waiting.stage == .waitingForApple)
        #expect(waiting.canCancelSubmission)
    }

    // The table's last row, a language that isn't live, keeps the tab:
    // `StorePageNextVersionTests.aLanguageThatIsntLiveKeepsTheTab`.

    // MARK: - Out, and on its way

    /// App Store Connect says Ready for Distribution during a phased
    /// release too: the version is out, and the next one is another.
    @Test func aVersionThatWentOutIsTheLiveOne() {
        let out = Fixtures.version("1.4", .readyForDistribution)
        let context = StoreVersionContext(appID: Fixtures.appID, platform: "IOS", versions: [out])
        #expect(context.liveNumber == "1.4")
        #expect(context.stage == .notStarted)
        #expect(context.openingTab == .live)
        #expect(context.nextNumber == "1.5")
    }

    @Test func appStoreConnectsNextVersionWinsOverADraft() {
        let draft = QueuedAppVersion(appID: Fixtures.appID, version: NewAppVersion(versionString: "2.0", platform: "IOS"))
        let context = StoreVersionContext(
            appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.version("1.4", .prepareForSubmission), Fixtures.live], draft: draft
        )
        #expect(context.nextNumber == "1.4")
        #expect(context.next.local == nil)
        #expect(context.version(on: .next)?.id == "IOS-1.4")
        #expect(context.version(on: .live)?.id == "IOS-1.3")
    }

    /// A state Apple adds later: shown as with Apple, with nothing to
    /// change, cancel or release.
    @Test func anUnknownStateIsToRead() {
        #expect(ListingVersionState(apiValue: "SOMETHING_NEW") == .unknown)
        let context = Fixtures.context(.unknown)
        #expect(context.stage == .waitingForApple)
        #expect(context.openingTab == .next)
        #expect(!context.canEditTexts)
        #expect(!context.canEditScreenshots)
        #expect(!context.canCancelSubmission)
        #expect(!context.canRelease)
        // One older than the live version isn't a next one.
        let old = StoreVersionContext(appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.live, Fixtures.version("1.1", .unknown)])
        #expect(old.stage == .notStarted)
    }

    @Test func eachPlatformHasItsOwn() {
        let versions = [
            Fixtures.version("1.4", .inReview), Fixtures.live,
            Fixtures.version("2.1", .readyForDistribution, platform: "MAC_OS"),
        ]
        let iOS = StoreVersionContext(appID: Fixtures.appID, platform: "IOS", versions: versions)
        let mac = StoreVersionContext(appID: Fixtures.appID, platform: "MAC_OS", versions: versions)
        #expect(iOS.stage == .inReview)
        #expect(mac.stage == .notStarted)
        #expect(mac.liveNumber == "2.1")
        #expect(mac.nextNumber == "2.2")
        #expect(mac.platformTitle == "macOS")
    }
}
