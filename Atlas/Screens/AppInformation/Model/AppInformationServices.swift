//
//  AppInformationServices.swift
//  Atlas
//

import Foundation

/// What the App Information section needs from outside itself. `LiveAppInformationServices`
/// talks to App Store Connect; tests and DEBUG scenes use canned data.
@MainActor
protocol AppInformationServices {
    /// The numbers the overview cards and the sidebar show for one app.
    func summary(for app: StoreApp) async throws -> AppInformationSummary

    /// General, Age Rating, App Review and Export Compliance for the version
    /// with `versionID`, or the next one (else the live one).
    func content(for app: StoreApp, versionID: String?) async throws -> AppInformationContent

    /// The accessibility declarations, the families they're for and the
    /// accessibility URL.
    func accessibility(for app: StoreApp) async throws -> AccessibilityContent

    /// Where the app is sold and what Apple finds missing there, for App
    /// Compliance.
    func compliance(for app: StoreApp) async throws -> ComplianceContent

    /// The labels Apple gave the app, with the English (U.S.) name and
    /// subtitle of `appInfoID` for the preview when it's known.
    func appTags(for app: StoreApp, appInfoID: String?) async throws -> AppTagsContent

    /// Each locale's Privacy Policy URL and User Privacy Choices URL.
    func privacyURLs(for app: StoreApp) async throws -> PrivacyURLsContent

    /// The app's own license agreement, or Apple's standard one. App
    /// Review's checks read it here too.
    func licenseAgreement(for app: StoreApp) async throws -> LicenseAgreementContent

    /// Every country and region App Store Connect has, by name: where an
    /// agreement of your own can apply.
    func storeTerritories() async throws -> [AppTerritory]

    /// The files kept for the reviewer with App Review details `detailID`.
    /// Only the App Review page asks: assistants never read them.
    func reviewerFiles(detailID: String) async throws -> [ReviewerFile]

    /// Saves Age Rating answers in App Store Connect right away: what the
    /// Overview's questions send, without Review & Push.
    func saveAgeRating(_ answers: [AgeRatingQuestion: AgeRatingAnswer], declarationID: String) async throws

    /// What App Information keeps on this Mac (override reason, export
    /// answers, assistants' evidence).
    var notes: any AppInformationNotesStore { get }

    /// The App Privacy worksheets. App Store Connect has no API for the
    /// questionnaire, so they're only kept on this Mac.
    var privacy: any PrivacyWorksheetStore { get }

    /// Where the demo account's password is kept: the Keychain.
    var secrets: any SecretStore { get }

    /// The App Review details of the version before the one in `content`,
    /// for the built-in suggestions; nil when there's none or it can't be
    /// read.
    func previousReview(for app: StoreApp, content: AppInformationContent) async -> AppInformationBuiltInSuggestions.PreviousReview?

    /// The day the built-in suggestions count from.
    var today: Date { get }

    /// The app's newest uploaded builds, newest first, for whether they
    /// arrive with their encryption answer set; empty when they can't be
    /// read (`AppInformationServices+RecentBuilds.swift`).
    func recentBuilds(for app: StoreApp) async -> [EncryptionKeyBuild]
}

extension AppInformationServices {
    var today: Date { .now }

    func reviewerFiles(detailID _: String) async throws -> [ReviewerFile] { [] }

    /// Apple's standard agreement.
    func licenseAgreement(for _: StoreApp) async throws -> LicenseAgreementContent { .standard }

    func storeTerritories() async throws -> [AppTerritory] { [] }

    /// Previews and tests keep nothing.
    func saveAgeRating(_: [AgeRatingQuestion: AgeRatingAnswer], declarationID _: String) async throws {}

    /// An app without tags.
    func appTags(for _: StoreApp, appInfoID _: String?) async throws -> AppTagsContent {
        AppTagsContent(tags: [])
    }

    /// No countries and regions: nothing to check against.
    func compliance(for _: StoreApp) async throws -> ComplianceContent {
        ComplianceContent(territories: nil)
    }

    func previousReview(for _: StoreApp, content _: AppInformationContent) async -> AppInformationBuiltInSuggestions.PreviousReview? {
        nil
    }
}
