//
//  SampleAppInformationContent+License.swift
//  Atlas
//

import Foundation

/// Lumen Journal's own license agreement, for the scenes that have one.
extension SampleAppInformationContent {
    static let licenseID = "lumen-license"

    static let license = CustomLicenseAgreement(
        text: """
        Lumen Journal Terms of Use

        1. Your license. Northpier Studio lets you use Lumen Journal on the Apple devices you own or control.
        2. Lumen Plus. The subscription renews until you cancel it in your Apple Account.
        3. Your entries. They belong to you. We don't read them.
        4. Apple. This agreement is between you and Northpier Studio, not Apple, and Apple may enforce it.

        Questions: support@northpier.example
        """,
        territoryIDs: ["CAN", "GBR", "USA"]
    )
}
