//
//  AppStoreConnectClient+AppInformation.swift
//  Atlas
//

import Foundation

// App Information's reads: the app's content rights, accessibility URL and
// streamlined purchasing,
// versions with copyright and release, the app info's categories and age
// rating, a version's review details and build, and encryption
// declarations. Writes are `PushRequest`s queued as pending changes.
extension AppStoreConnectClient {
    private static let pageLimit = URLQueryItem(name: "limit", value: "200")

    /// `GET /v1/apps/{id}` with content rights, the accessibility URL and
    /// streamlined purchasing.
    func appInformationApp(appID: String) async throws -> AppStoreConnectResource<AppInformationAppAttributes>? {
        let query = [URLQueryItem(name: "fields[apps]", value: "contentRightsDeclaration,accessibilityUrl,streamlinedPurchasingEnabled")]
        let document: AppInformationResourceDocument<AppInformationAppAttributes> = try await get(url("/v1/apps/\(appID)", query: query), as: .shared)
        return document.data.map { AppStoreConnectResource(type: $0.type, id: $0.id, attributes: $0.attributes) }
    }

    /// Every App Store version with its copyright and release
    /// (`GET /v1/apps/{id}/appStoreVersions`), from the same request as
    /// `appStoreVersions(appID:)`.
    func appStoreVersionReleases(appID: String) async throws -> [AppStoreConnectResource<AppStoreVersionReleaseAttributes>] {
        try await allPages(of: "/v1/apps/\(appID)/appStoreVersions", query: [Self.pageLimit], as: .shared)
    }

    /// One app info with its rating and category linkages
    /// (`GET /v1/appInfos/{id}?include=primaryCategory,…`).
    func appInfoDetail(appInfoID: String) async throws -> AppInformationResourceDocument<AppInfoRatingAttributes>.Resource? {
        let include = ["primaryCategory", "secondaryCategory"]
            + AppInformationChangeBuilder.subcategoryRelationships + AppInformationChangeBuilder.secondarySubcategoryRelationships
        let document: AppInformationResourceDocument<AppInfoRatingAttributes> = try await get(
            url("/v1/appInfos/\(appInfoID)", query: [URLQueryItem(name: "include", value: include.joined(separator: ","))]), as: .shared
        )
        return document.data
    }

    /// The app info's questionnaire (`GET /v1/appInfos/{id}/ageRatingDeclaration`).
    func ageRatingDeclaration(appInfoID: String) async throws -> AppInformationResourceDocument<AgeRatingDeclarationAttributes>.Resource? {
        try await optional("/v1/appInfos/\(appInfoID)/ageRatingDeclaration", as: .shared)
    }

    /// Apple's own age rating in each country, by territory ID
    /// (`GET /v1/appInfos/{id}/territoryAgeRatings`). It replaces the app
    /// info's deprecated `appStoreAgeRating`.
    func territoryAgeRatings(appInfoID: String) async throws -> [String: String] {
        let query = [
            URLQueryItem(name: "fields[territoryAgeRatings]", value: "appStoreAgeRating,territory"),
            URLQueryItem(name: "fields[territories]", value: "currency"),
            URLQueryItem(name: "include", value: "territory"),
            URLQueryItem(name: "limit", value: "200"),
        ]
        var next: URL? = url("/v1/appInfos/\(appInfoID)/territoryAgeRatings", query: query)
        var ratings: [String: String] = [:]
        while let pageURL = next {
            let page: AppStoreConnectLinkedPage<TerritoryAgeRatingAttributes> = try await get(pageURL, as: .shared)
            for resource in page.data {
                guard let territoryID = resource.relationshipID("territory") else { continue }
                ratings[territoryID] = resource.attributes.appStoreAgeRating
            }
            next = page.links?.next
        }
        return ratings
    }

    /// The version's review details; nil when it has none yet
    /// (`GET /v1/appStoreVersions/{id}/appStoreReviewDetail`).
    func appStoreReviewDetail(versionID: String) async throws -> AppInformationResourceDocument<AppStoreReviewDetailAttributes>.Resource? {
        try await optional("/v1/appStoreVersions/\(versionID)/appStoreReviewDetail")
    }

    /// The build attached to the version; nil when none is
    /// (`GET /v1/appStoreVersions/{id}/build`).
    func versionBuild(versionID: String) async throws -> AppInformationResourceDocument<BuildEncryptionAttributes>.Resource? {
        try await optional("/v1/appStoreVersions/\(versionID)/build")
    }

    /// The app's encryption declarations, each with its document
    /// (`GET /v1/appEncryptionDeclarations?filter[app]={id}`). Apple no
    /// longer serves the app's `appEncryptionDeclarations` relationship.
    func appEncryptionDeclarations(appID: String) async throws -> EncryptionDeclarationsDocument {
        let query = [
            URLQueryItem(name: "filter[app]", value: appID),
            URLQueryItem(name: "include", value: "appEncryptionDeclarationDocument"),
            Self.pageLimit,
        ]
        var next: URL? = url("/v1/appEncryptionDeclarations", query: query)
        var all = EncryptionDeclarationsDocument(data: [], included: [])
        while let pageURL = next {
            let page: EncryptionDeclarationsDocument = try await get(pageURL, as: .shared)
            all.data += page.data
            all.included? += page.included ?? []
            next = page.links?.next
        }
        return all
    }

    /// A to-one resource that may not exist: `data: null` or a 404 is nil.
    func optional<Attributes>(
        _ path: String, query: [URLQueryItem] = [], as kind: AppStoreConnectReadKind = .section
    ) async throws -> AppInformationResourceDocument<Attributes>.Resource? {
        do {
            let document: AppInformationResourceDocument<Attributes> = try await get(url(path, query: query), as: kind)
            return document.data
        } catch AppStoreConnectError.notFound {
            return nil
        }
    }
}
