//
//  LicenseAgreementState.swift
//  Atlas
//

import Foundation

/// What General's License agreement needs: the app's agreement and every
/// country App Store Connect has, where one of your own can apply.
struct LicenseAgreementState: Hashable, Sendable {
    var content: LicenseAgreementContent
    /// By name.
    var territories: [AppTerritory]
}
