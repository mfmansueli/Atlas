//
//  AppInformationContentLoader.swift
//  Atlas
//

import Foundation

/// Reads one app's App Information from App Store Connect: its versions,
/// the app info being prepared (else the live one) with categories and the
/// age rating questionnaire, content rights, streamlined purchasing, and for the chosen version its
/// copyright, release, review details and build. What doesn't need another
/// answer first is asked at the same time; the client says how many at once
/// (`AppStoreConnectReadSlots`). The answers are taken in a fixed order, so
/// when several fail the same one is always the page's error.
struct AppInformationContentLoader: Sendable {
    let client: AppStoreConnectClient

    func content(for app: StoreApp, versionID: String?) async throws -> AppInformationContent {
        async let versionReads = client.appStoreVersionReleases(appID: app.id)
        async let appInfoReads = client.appInfos(appID: app.id)
        async let appRead = client.appInformationApp(appID: app.id)
        async let declarationReads = encryptionDeclarations(appID: app.id)

        let versionResources = try await versionReads
        let platforms = versionResources.map(\.attributes.platform)
        let versions = StorePageVersion.pickerVersions(from: versionResources.compactMap {
            Self.version($0, isFirstVersion: StorePageVersion.isOnlyVersion(of: $0.attributes.platform, among: platforms))
        })
        let version = versions.first { $0.id == versionID } ?? StorePageVersion.preferred(in: versions)
        let release = versionResources.first { $0.id == version?.id }?.attributes

        // Both need only the version, so they don't wait for the app infos.
        async let detailRead = reviewDetail(versionID: version?.id)
        async let buildRead = build(versionID: version?.id)

        let appInfos = try await appInfoReads
        guard let preferredInfo = StorePageContentLoader.preferredAppInfo(in: appInfos) else {
            throw AppStoreConnectError.notFound(detail: String(localized: "This app has no app information yet."))
        }
        let appInfoID = preferredInfo.id
        async let appInfoRead = client.appInfoDetail(appInfoID: appInfoID)
        async let ageRatingRead = ageRating(appInfoID: appInfoID)

        let appInfo = try await appInfoRead
        let appResource = try await appRead
        let (declaration, territories) = try await ageRatingRead

        var ids = AppInformationResourceIDs(appID: app.id, appInfoID: appInfoID, ageRatingDeclarationID: declaration?.id, versionID: version?.id)
        var review = AppReviewValues()
        var export = ExportComplianceValues()
        if let detail = try await detailRead {
            ids.reviewDetailID = detail.id
            review = Self.review(detail.attributes)
        }
        if let build = try await buildRead {
            export = ExportComplianceValues(
                buildID: build.id,
                buildNumber: build.attributes.version,
                usesNonExemptEncryption: build.attributes.usesNonExemptEncryption
            )
        }
        let declarations = try await declarationReads
        export.declaredAnswers = Self.declaredAnswers(declarations.data)
        export.declarations = Self.declarations(declarations)

        return AppInformationContent(
            versions: versions,
            version: version,
            ids: ids,
            general: Self.general(appInfo: appInfo, app: appResource?.attributes, release: release),
            ageRating: Self.ageRating(
                declaration?.attributes,
                currentRating: appInfo?.attributes.appStoreAgeRating,
                territories: territories.flatMap { $0.isEmpty ? nil : AgeRatingTerritoryValues(values: $0) }
            ),
            review: review,
            export: export,
            appInfoState: preferredInfo.attributes.infoState
        )
    }

    private func reviewDetail(versionID: String?) async throws -> AppInformationResourceDocument<AppStoreReviewDetailAttributes>.Resource? {
        guard let versionID else { return nil }
        return try await client.appStoreReviewDetail(versionID: versionID)
    }

    private func build(versionID: String?) async throws -> AppInformationResourceDocument<BuildEncryptionAttributes>.Resource? {
        guard let versionID else { return nil }
        return try await client.versionBuild(versionID: versionID)
    }

    /// The questionnaire, and with one Apple's rating in each country: only
    /// the page's second opinion, so without it the calculation stands.
    private func ageRating(
        appInfoID: String
    ) async throws -> (declaration: AppInformationResourceDocument<AgeRatingDeclarationAttributes>.Resource?, territories: [String: String]?) {
        guard let declaration = try await client.ageRatingDeclaration(appInfoID: appInfoID) else { return (nil, nil) }
        return await (declaration, try? client.territoryAgeRatings(appInfoID: appInfoID))
    }

    /// Declared answers only fill in Export Compliance, so a list App Store
    /// Connect can't find leaves them out instead of failing every page.
    private func encryptionDeclarations(appID: String) async throws -> EncryptionDeclarationsDocument {
        do {
            return try await client.appEncryptionDeclarations(appID: appID)
        } catch AppStoreConnectError.notFound {
            return EncryptionDeclarationsDocument(data: [])
        }
    }

    // MARK: - Mapping

    /// A version Atlas shows (`ListingVersionState.init(listed:)`).
    static func version(_ resource: AppStoreConnectResource<AppStoreVersionReleaseAttributes>, isFirstVersion: Bool) -> StorePageVersion? {
        guard let state = state(of: resource.attributes) else { return nil }
        return StorePageVersion(
            id: resource.id,
            listingVersion: ListingVersion(resource.attributes.versionString, state: state, isFirstVersion: isFirstVersion),
            platform: resource.attributes.platform,
            createdDate: resource.attributes.createdDate.flatMap { try? Date($0, strategy: .iso8601) }
        )
    }

    static func state(of attributes: AppStoreVersionReleaseAttributes) -> ListingVersionState? {
        ListingVersionState(listed: attributes.state ?? attributes.appStoreState)
    }

    static func general(
        appInfo: AppInformationResourceDocument<AppInfoRatingAttributes>.Resource?,
        app: AppInformationAppAttributes?,
        release: AppStoreVersionReleaseAttributes?
    ) -> GeneralValues {
        let rights = app?.contentRightsDeclaration.flatMap(ContentRights.init(rawValue:))
        return GeneralValues(
            primaryCategory: appInfo?.relationshipID("primaryCategory"),
            secondaryCategory: appInfo?.relationshipID("secondaryCategory"),
            gamesSubcategories: AppInformationChangeBuilder.subcategoryRelationships.compactMap { appInfo?.relationshipID($0) },
            secondaryGamesSubcategories: AppInformationChangeBuilder.secondarySubcategoryRelationships.compactMap { appInfo?.relationshipID($0) },
            contentRights: rights,
            rightsConfirmed: rights == .usesThirdPartyContent,
            copyright: release?.copyright ?? "",
            release: release?.releaseType.flatMap(ReleaseOption.init(rawValue:)),
            earliestReleaseDate: release?.earliestReleaseDate.flatMap(AppInformationChangeBuilder.date),
            streamlinedPurchasing: app?.streamlinedPurchasingEnabled
        )
    }

    /// `currentRating` is the app info's, for when the countries' couldn't be
    /// read.
    static func ageRating(
        _ attributes: AgeRatingDeclarationAttributes?,
        currentRating: String?,
        territories: AgeRatingTerritoryValues? = nil
    ) -> AgeRatingValues {
        let values = attributes?.values ?? [:]
        let override = attributes?.ageRatingOverride.flatMap { AgeRating(apiValue: $0) }
        return AgeRatingValues(
            answers: AgeRatingAnswers(attributes: values),
            override: override,
            currentRating: (territories?.everywhereElse ?? currentRating).map(AgeRatingTerritoryValues.title),
            territories: territories,
            apiValues: values
        )
    }

    static func review(_ attributes: AppStoreReviewDetailAttributes) -> AppReviewValues {
        AppReviewValues(
            firstName: attributes.contactFirstName ?? "",
            lastName: attributes.contactLastName ?? "",
            phone: attributes.contactPhone ?? "",
            email: attributes.contactEmail ?? "",
            signInRequired: attributes.demoAccountRequired ?? false,
            userName: attributes.demoAccountName ?? "",
            password: attributes.demoAccountPassword ?? "",
            notes: attributes.notes ?? ""
        )
    }

    /// The newest declaration's answers, when there's one.
    static func declaredAnswers(_ declarations: [EncryptionDeclarationsDocument.Declaration]) -> ExportComplianceAnswers? {
        let newest = declarations.max { ($0.attributes.createdDate ?? "") < ($1.attributes.createdDate ?? "") }
        return newest.map { answers(of: $0.attributes) }
    }

    /// Every declaration, newest first, for `get_export_compliance` and a
    /// build's link to one.
    static func declarations(_ page: EncryptionDeclarationsDocument) -> [ExportEncryptionDeclaration] {
        let documents = Dictionary((page.included ?? []).map { ($0.id, $0.attributes) }) { first, _ in first }
        return page.data
            .sorted { ($0.attributes.createdDate ?? "") > ($1.attributes.createdDate ?? "") }
            .map { resource in
                let attributes = resource.attributes
                return ExportEncryptionDeclaration(
                    id: resource.id,
                    state: attributes.appEncryptionDeclarationState,
                    codeValue: attributes.codeValue,
                    createdDate: attributes.createdDate,
                    appDescription: attributes.appDescription,
                    answers: answers(of: attributes),
                    document: resource.relationshipID("appEncryptionDeclarationDocument").flatMap { id in
                        documents[id].map {
                            EncryptionDocument(id: id, fileName: $0.fileName, fileSize: $0.fileSize, state: $0.assetDeliveryState?.state)
                        }
                    }
                )
            }
    }

    private static func answers(of attributes: AppEncryptionDeclarationAttributes) -> ExportComplianceAnswers {
        let pairs: [(ExportComplianceQuestion, Bool?)] = [
            (.usesEncryption, attributes.usesEncryption),
            (.isExempt, attributes.exempt),
            (.proprietary, attributes.containsProprietaryCryptography),
            (.thirdParty, attributes.containsThirdPartyCryptography),
            (.availableInFrance, attributes.availableOnFrenchStore),
        ]
        return ExportComplianceAnswers(answers: Dictionary(uniqueKeysWithValues: pairs.compactMap { question, value in value.map { (question, $0) } }))
    }
}
