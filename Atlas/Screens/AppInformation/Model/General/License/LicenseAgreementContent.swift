//
//  LicenseAgreementContent.swift
//  Atlas
//

import Foundation

/// The app's license agreement as App Store Connect has it: your own, or
/// without one Apple's standard agreement.
struct LicenseAgreementContent: Hashable, Sendable {
    /// The `endUserLicenseAgreements` resource; nil with Apple's.
    var id: String?
    var custom: CustomLicenseAgreement?

    /// Apple's standard agreement.
    static let standard = LicenseAgreementContent()
}
