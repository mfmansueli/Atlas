//
//  EndUserLicenseAgreementAttributes.swift
//  Atlas
//

import Foundation

/// The `endUserLicenseAgreements` attribute App Information reads: the
/// text of the app's own license agreement.
struct EndUserLicenseAgreementAttributes: Decodable, Sendable {
    var agreementText: String?
}
