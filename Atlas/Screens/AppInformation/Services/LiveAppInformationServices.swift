//
//  LiveAppInformationServices.swift
//  Atlas
//

import Foundation

/// The real `AppInformationServices`, backed by App Store Connect. What
/// doesn't depend on something else is read at the same time, a few requests
/// at once (`AppStoreConnectReadSlots.appInformation`).
@MainActor
struct LiveAppInformationServices: AppInformationServices {
    let client: AppStoreConnectClient
    var notes: any AppInformationNotesStore = DefaultsAppInformationNotesStore.shared
    var privacy: any PrivacyWorksheetStore = FilePrivacyWorksheetStore.shared
    var secrets: any SecretStore = KeychainSecretStore()

    /// The rating App Store Connect shows, whether App Review has what it
    /// needs, the App Privacy worksheet kept on this Mac (App Privacy has no
    /// API), and how many locales have privacy URLs. URLs that can't be
    /// read leave their card out rather than failing the summary.
    func summary(for app: StoreApp) async throws -> AppInformationSummary {
        async let urlReads = try? privacyURLs(for: app)
        let content = try await content(for: app, versionID: nil)
        // Before the first release nothing is on sale yet.
        let isReleased = content.versions.contains { $0.state.isLive }
        let sold = isReleased ? try? await compliance(for: app) : nil
        let urls = await urlReads
        return AppInformationSummary(
            ageRating: content.ageRating.currentRating,
            // Without the questionnaire Atlas can't say what's missing.
            unansweredAgeRating: content.ids.ageRatingDeclarationID == nil ? [] : content.ageRating.unanswered,
            offSale: sold.map(OffSaleNotice.notices) ?? [],
            category: content.general.primaryCategory.map { AppCategory.name(for: $0) },
            privacy: AppInformationSummary.Privacy(worksheet: privacy.worksheet(for: app.id)),
            privacyURLs: urls.map { AppInformationSummary.PrivacyURLs(table: PrivacyURLsTable(appID: app.id, content: $0, changes: [])) },
            isAppReviewComplete: content.review.isComplete
        )
    }

    func content(for app: StoreApp, versionID: String?) async throws -> AppInformationContent {
        try await AppInformationContentLoader(client: client).content(for: app, versionID: versionID)
    }

    /// One PATCH with every answer, so Apple takes them all or none.
    func saveAgeRating(_ answers: [AgeRatingQuestion: AgeRatingAnswer], declarationID: String) async throws {
        guard !answers.isEmpty else { return }
        let attributes = Dictionary(uniqueKeysWithValues: answers.map { ($0.key.apiKey, $0.value.apiValue) })
        _ = try await client.send(AppInformationChangeBuilder.patch("ageRatingDeclarations", id: declarationID, attributes: attributes))
    }

    func accessibility(for app: StoreApp) async throws -> AccessibilityContent {
        try await AccessibilityContentLoader(client: client).content(for: app)
    }

    func compliance(for app: StoreApp) async throws -> ComplianceContent {
        try await ComplianceContentLoader(client: client).content(for: app)
    }

    func appTags(for app: StoreApp, appInfoID: String?) async throws -> AppTagsContent {
        try await AppTagsContentLoader(client: client).content(for: app, appInfoID: appInfoID)
    }

    func privacyURLs(for app: StoreApp) async throws -> PrivacyURLsContent {
        try await PrivacyURLsLoader(client: client).content(for: app)
    }

    func licenseAgreement(for app: StoreApp) async throws -> LicenseAgreementContent {
        try await LicenseAgreementLoader(client: client).content(appID: app.id)
    }

    func storeTerritories() async throws -> [AppTerritory] {
        let territories = try await AppPriceAvailabilityMapper.territories(client.territories())
        guard !territories.isEmpty else { throw AppStoreConnectError.unexpectedPayload }
        return territories
    }

    func reviewerFiles(detailID: String) async throws -> [ReviewerFile] {
        try await ReviewerFilesLoader(client: client).files(detailID: detailID)
    }

    /// The newest version older than the shown one that can't change any
    /// more: the one whose contact details App Review last had.
    func previousReview(for _: StoreApp, content: AppInformationContent) async -> AppInformationBuiltInSuggestions.PreviousReview? {
        guard let version = content.version, let index = content.versions.firstIndex(of: version),
              let previous = content.versions[(index + 1)...].first(where: { !$0.isEditable }),
              let detail = try? await client.appStoreReviewDetail(versionID: previous.id) else { return nil }
        return AppInformationBuiltInSuggestions.PreviousReview(
            versionString: previous.versionString,
            review: AppInformationContentLoader.review(detail.attributes)
        )
    }
}
