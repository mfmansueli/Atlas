//
//  WaitingSuggestionsTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// While Apple has the version, what was suggested for its texts, General
/// and screenshots waits: out of the badges, and back once it can change.
@MainActor
@Suite("Suggestions while Apple has the version")
struct WaitingSuggestionsTests {
    private typealias Fixtures = StoreVersionFixtures

    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let suggestions = FieldSuggestionStore()
    private let screenshots = ScreenshotsDocumentCenter(diskStore: nil)
    private let appID = StoreVersionFixtures.appID

    init() {
        versions = StoreVersionStore(queue: queue)
        suggestions.follow(versions)
        screenshots.didSave(ScreenshotsSampleDocuments.standard, appID: appID)
        let claude = SuggestionSource.assistant(client: "Claude Code")
        let targets: [SuggestionTarget] = [
            .storePage(.englishUS, .whatsNew), .storePage(.german, .keywords), .appInformation(.copyright), .appInformation(.secondaryCategory),
            .appInformation(.notes),
        ]
        for target in targets {
            suggestions.add(appID: appID, target: target, value: "New", reason: "", source: claude)
        }
    }

    private func read(_ state: ListingVersionState) {
        versions.note(versions: [Fixtures.version("1.4", state), Fixtures.live], for: appID)
    }

    private var counts: SectionBadgeCounts {
        SectionBadgeCounts(appID: appID, suggestions: suggestions, screenshots: screenshots, captionsWait: versions.captionsWait(for: appID))
    }

    @Test(arguments: [
        ListingVersionState.waitingForReview, .inReview, .accepted, .pendingDeveloperRelease, .pendingAppleRelease, .processingForDistribution,
    ])
    func theyLeaveTheBadgesAndComeBack(state: ListingVersionState) {
        read(.prepareForSubmission)
        #expect(counts.count(for: .storePage) == 2)
        #expect(counts.count(for: .appInformation) == 3)
        #expect(counts.count(for: .screenshots) == 3)

        read(state)
        #expect(counts.count(for: .storePage) == 0)
        // App Review's notes can change at any time.
        #expect(counts.count(for: .appInformation) == 1)
        #expect(counts.count(for: .screenshots) == 0)
        #expect(suggestions.waiting(for: appID, area: .storePage).count == 2)
        #expect(suggestions.waiting(for: appID, area: .appInformation).count == 2)

        read(.rejected)
        #expect(counts.count(for: .storePage) == 2)
        #expect(counts.count(for: .appInformation) == 3)
        #expect(counts.count(for: .screenshots) == 3)
    }

    /// In a draft submission the texts can change and the screenshots can't.
    @Test func inADraftSubmissionOnlyCaptionsWait() {
        read(.readyForReview)
        #expect(counts.count(for: .storePage) == 2)
        #expect(counts.count(for: .appInformation) == 3)
        #expect(counts.count(for: .screenshots) == 0)
    }

    /// With 1.3 on the App Store and nothing after it, they're for 1.4.
    @Test func theyreForTheNextVersionOnceItsOut() {
        versions.note(versions: [Fixtures.live], for: appID)
        #expect(counts.count(for: .storePage) == 2)
        #expect(counts.count(for: .screenshots) == 3)
    }

    @Test func nothingWaitsBeforeTheVersionsWereRead() {
        #expect(!versions.captionsWait(for: appID))
        #expect(counts.count(for: .storePage) == 2)
    }
}
#endif
