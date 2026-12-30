//
//  StoreVersionContextFieldsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What Apple lets change in each state: the version's texts by its own
/// state, name, subtitle, privacy policy URL and categories by the app
/// info's, and Promotional Text and Copyright at any time.
@MainActor
@Suite("Store version context: what can change")
struct StoreVersionContextFieldsTests {
    private typealias Fixtures = StoreVersionFixtures

    @Test(arguments: ListingField.allCases)
    func onTheAppStoreOnlyPromotionalTextChanges(field: ListingField) {
        #expect(Fixtures.liveOnly().canEdit(field, on: .live) == (field == .promotionalText))
        // Whatever Apple is doing with the next one.
        #expect(Fixtures.context(.inReview).canEdit(field, on: .live) == (field == .promotionalText))
    }

    @Test func beforeTheFirstVersionIsOutNothingIsThere() {
        let first = StoreVersionContext(
            appID: Fixtures.appID, platform: "IOS", versions: [Fixtures.version("1.0", .prepareForSubmission, isFirst: true)]
        )
        #expect(!first.canEdit(.promotionalText, on: .live))
        #expect(first.canEdit(.promotionalText, on: .next))
        #expect(!first.canEdit(.whatsNew, on: .next))
    }

    @Test(arguments: [
        ListingVersionState.prepareForSubmission, .readyForReview, .developerRejected, .rejected, .metadataRejected, .invalidBinary,
    ])
    func everyTextChangesWhileItsBeingWritten(state: ListingVersionState) {
        let context = Fixtures.context(state)
        #expect(ListingField.allCases.allSatisfy { context.canEdit($0, on: .next) })
        #expect(StoreVersionGeneralField.allCases.allSatisfy(context.canEdit))
        // Added to a submission that isn't sent: texts, but no images.
        #expect(context.canEditScreenshots == (state != .readyForReview))
    }

    @Test(arguments: [
        ListingVersionState.waitingForReview, .inReview, .waitingForExportCompliance, .accepted, .pendingDeveloperRelease, .pendingAppleRelease,
        .processingForDistribution, .unknown,
    ])
    func whileAppleHasItOnlyCopyrightAndLanguageChange(state: ListingVersionState) {
        let context = Fixtures.context(state)
        #expect(!ListingField.allCases.contains { context.canEdit($0, on: .next) })
        #expect(!context.canEditScreenshots)
        #expect(StoreVersionGeneralField.allCases.filter(context.canEdit) == [.copyright, .primaryLanguage])
    }

    /// Apple keeps the two states apart: the app info's decides its own
    /// fields.
    @Test func theAppInfosStateDecidesItsFields() {
        let locked = Fixtures.context(.prepareForSubmission, appInfoState: .waitingForReview)
        #expect(locked.canEdit(.description, on: .next))
        #expect(!locked.canEdit(.name, on: .next))
        #expect(!locked.canEdit(.subtitle, on: .next))
        #expect(!locked.canEdit(.privacyPolicyURL, on: .next))
        #expect(!locked.canEdit(.primaryCategory))
        #expect(locked.canEdit(.contentRights))

        let open = Fixtures.context(.waitingForReview, appInfoState: .developerRejected)
        #expect(!open.canEdit(.description, on: .next))
        #expect(open.canEdit(.name, on: .next))
        #expect(open.canEdit(.secondaryCategory))
        #expect(!open.canEdit(.versionRelease))
    }

    @Test(arguments: [("PREPARE_FOR_SUBMISSION", true), ("REJECTED", true), ("DEVELOPER_REJECTED", true), ("READY_FOR_REVIEW", true)])
    func appInfoStatesThatTakeChanges(apiValue: String, isEditable: Bool) {
        #expect(AppInfoState(apiValue: apiValue).isEditable == isEditable)
    }

    @Test(arguments: ["WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED", "PENDING_RELEASE", "READY_FOR_DISTRIBUTION", "REPLACED_WITH_NEW_INFO", "SOMETHING_NEW"])
    func appInfoStatesThatDont(apiValue: String) {
        #expect(!AppInfoState(apiValue: apiValue).isEditable)
    }

    @Test func anAppInfoWithoutAStateCantChange() {
        #expect(AppInfoState(apiValue: nil) == .unknown)
        #expect(!Fixtures.context(.prepareForSubmission, appInfoState: .unknown).canEdit(.name, on: .next))
    }

    /// A version App Store Connect doesn't have gets its app info with it,
    /// and its screenshots after the push.
    @Test func aLocalVersionTakesEverything() {
        let context = Fixtures.liveOnly(isStarted: true)
        #expect(ListingField.allCases.allSatisfy { context.canEdit($0, on: .next) })
        #expect(StoreVersionGeneralField.allCases.allSatisfy(context.canEdit))
        #expect(context.canEditScreenshots)
        #expect(context.screenshotsWaitForPush)
        #expect(!Fixtures.context(.prepareForSubmission).screenshotsWaitForPush)
    }
}
