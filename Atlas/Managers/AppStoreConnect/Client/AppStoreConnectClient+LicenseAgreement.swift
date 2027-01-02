//
//  AppStoreConnectClient+LicenseAgreement.swift
//  Atlas
//

import Foundation

/// The app's own license agreement, which App Information's General shows
/// and App Review's checks read.
extension AppStoreConnectClient {
    /// The agreement (`GET /v1/apps/{id}/endUserLicenseAgreement`); nil when
    /// the app uses Apple's standard one.
    func endUserLicenseAgreement(appID: String) async throws -> AppInformationResourceDocument<EndUserLicenseAgreementAttributes>.Resource? {
        try await optional(
            LicenseAgreementRemoval.path(appID: appID), query: [URLQueryItem(name: "fields[endUserLicenseAgreements]", value: "agreementText")]
        )
    }

    /// The IDs of the countries it's for
    /// (`GET /v1/endUserLicenseAgreements/{id}/territories`).
    func licenseAgreementTerritoryIDs(agreementID: String) async throws -> [String] {
        let territories: [AppStoreConnectResource<TerritoryAttributes>] = try await allPages(
            of: "\(LicenseAgreementWriteDocument.collectionPath)/\(agreementID)/territories",
            query: [URLQueryItem(name: "fields[territories]", value: "currency"), URLQueryItem(name: "limit", value: "200")]
        )
        return territories.map(\.id)
    }
}
