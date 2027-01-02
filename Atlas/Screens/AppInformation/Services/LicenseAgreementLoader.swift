//
//  LicenseAgreementLoader.swift
//  Atlas
//

import Foundation

/// Reads the app's license agreement from App Store Connect, for App
/// Information and for App Review's checks: the one place that does. No
/// agreement (`data: null` or a 404) means Apple's standard one applies.
struct LicenseAgreementLoader: Sendable {
    let client: AppStoreConnectClient

    func content(appID: StoreApp.ID) async throws -> LicenseAgreementContent {
        guard let agreement = try await client.endUserLicenseAgreement(appID: appID) else { return .standard }
        let territoryIDs = try await client.licenseAgreementTerritoryIDs(agreementID: agreement.id)
        return LicenseAgreementContent(
            id: agreement.id,
            custom: CustomLicenseAgreement(text: agreement.attributes.agreementText ?? "", territoryIDs: Set(territoryIDs))
        )
    }
}
