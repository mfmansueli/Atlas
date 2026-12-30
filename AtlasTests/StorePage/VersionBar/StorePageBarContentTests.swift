//
//  StorePageBarContentTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// README-DS §20's table, a test per row: what the bar says, in which
/// colour, and what it offers.
@MainActor
@Suite("Store Page version bar")
struct StorePageBarContentTests {
    private typealias Fixtures = StoreVersionFixtures
    private typealias Facts = StorePageBarContent.Facts

    // MARK: - On the App Store

    @Test func whatPeopleSeeNowOffersTheNextVersion() {
        for context in [Fixtures.liveOnly(), Fixtures.liveOnly(isStarted: true), Fixtures.context(.rejected)] {
            let content = StorePageBarContent(context, tab: .live)
            #expect(content.tone == .read)
            #expect(content.title == "This is what people see now")
            #expect(content.text == "You can only change Promotional Text here. Everything else goes in 1.4.")
            #expect(content.action == .edit)
            #expect(!content.takesSuggestions)
        }
    }

    @Test func whileAppleHasTheNextOneTheresNothingToEditFor() {
        let content = StorePageBarContent(Fixtures.context(.inReview), tab: .live, facts: Facts(waiting: 4))
        #expect(content.text == "You can only change Promotional Text here. The next version is with Apple.")
        #expect(content.action == .none)
        #expect(content.tone == .read)
    }

    @Test func aLanguageThatIsntThereSaysWhosePagePeopleSee() {
        let facts = Facts(language: .hebrew, languagePeopleSee: .englishUS)
        let content = StorePageBarContent(Fixtures.liveOnly(), tab: .live, facts: facts)
        #expect(content.title == "Hebrew isn’t on the App Store yet")
        #expect(content.text == "People see the English (U.S.) page, below.")
        #expect(content.action == .writeLanguage)
        #expect(StorePageBarContent(Fixtures.context(.inReview), tab: .live, facts: facts).action == .none)
        // Its own page: the usual sentence.
        let german = StorePageBarContent(Fixtures.liveOnly(), tab: .live, facts: Facts(language: .german, languagePeopleSee: .german))
        #expect(german.title == "This is what people see now")
    }

    // MARK: - Next Version

    @Test func writingItSaysNobodySeesItYet() {
        let content = StorePageBarContent(Fixtures.liveOnly(isStarted: true), tab: .next)
        #expect(content.tone == .write)
        #expect(content.title == "You’re writing 1.4")
        #expect(content.text == "Nobody sees it until you push it and Apple approves it.")
        #expect(content.action == .none)
        #expect(content.takesSuggestions)
        let waiting = StorePageBarContent(Fixtures.liveOnly(), tab: .next, facts: Facts(restText: "27 more in 5 other languages"))
        #expect(waiting.text == "27 more in 5 other languages")
    }

    @Test func aFirstVersionSaysSo() {
        let context = StoreVersionContext(
            appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.version("1.0", .prepareForSubmission, isFirst: true)]
        )
        let content = StorePageBarContent(context, tab: .next)
        #expect(content.title == "You’re writing 1.0, your first version")
        #expect(content.text == "Nothing is on the App Store yet. People see this after Apple approves it.")
        #expect(content.takesSuggestions)
    }

    @Test(arguments: [(ListingVersionState.waitingForReview, "1.4 is waiting for Apple"), (.inReview, "Apple is reviewing 1.4")])
    func whatWasSentCanBeTakenBack(state: ListingVersionState, title: String) {
        let content = StorePageBarContent(Fixtures.context(state), tab: .next)
        #expect(content.title == title)
        #expect(content.text == "These are the texts you sent. To change one, cancel the submission first.")
        #expect(content.tone == .withApple)
        #expect(content.action == .release)
        #expect(!content.takesSuggestions)
    }

    @Test func itSaysHowManySuggestionsWait() {
        let some = StorePageBarContent(Fixtures.context(.inReview), tab: .next, facts: Facts(waiting: 12))
        #expect(some.text.hasSuffix("cancel the submission first. 12 suggestions wait until then."))
        let one = StorePageBarContent(Fixtures.context(.inReview), tab: .next, facts: Facts(waiting: 1))
        #expect(one.text.hasSuffix(" 1 suggestion waits until then."))
    }

    /// App Store Connect's API can't take it back there, so the bar doesn't
    /// say it can.
    @Test func waitingForExportComplianceHasNoCancel() {
        let content = StorePageBarContent(Fixtures.context(.waitingForExportCompliance), tab: .next)
        #expect(content.text == "These are the texts you sent.")
        #expect(content.action == .none)
    }

    @Test func anApprovalIsThePersonsToRelease() {
        let content = StorePageBarContent(Fixtures.context(.pendingDeveloperRelease), tab: .next)
        #expect(content.title == "Apple approved 1.4")
        #expect(content.text == "It isn’t out yet. These texts go out when you release it.")
        #expect(content.tone == .write)
        #expect(content.action == .release)
    }

    @Test func appleReleasesItWithoutAButton() {
        let content = StorePageBarContent(Fixtures.context(.pendingAppleRelease), tab: .next)
        #expect(content.text == "It isn’t out yet. Apple puts these texts on the App Store with it.")
        #expect(content.action == .none)
    }

    @Test func acceptedPointsToWhatStillNeedsAChange() {
        let content = StorePageBarContent(Fixtures.context(.accepted), tab: .next)
        #expect(content.title == "Apple accepted 1.4")
        #expect(content.text == "It isn’t out yet. Something else you sent needs a change before these texts go out.")
        #expect(content.action == .seeWhy)
        #expect(!content.takesSuggestions)
    }

    /// Rejected, it can change again: suggestions are back.
    @Test func aRejectionSaysWhyAndCanChange() {
        let content = StorePageBarContent(Fixtures.context(.rejected), tab: .next, facts: Facts(restText: "27 more in 5 other languages"))
        #expect(content.title == "Apple rejected 1.4")
        #expect(content.text == "Change what Apple asked for, then submit it again.")
        #expect(content.tone == .withApple)
        #expect(content.action == .seeWhy)
        #expect(content.takesSuggestions)
    }
}
