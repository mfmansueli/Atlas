//
//  DebugFixtures.swift
//  Atlas
//

#if DEBUG
import CryptoKit
import Foundation

/// Canned data for DEBUG scenes: the design's sample account, Northpier
/// Studio, and its apps. Illustrative only.
enum DebugFixtures {
    static let issuerID = "69a6de7f-3c2e-47e3-e053-5b8c7c11a4d1"
    static let keyID = "2X9R4HXF34"

    /// A freshly generated P-256 key in the same PKCS#8 PEM format as a
    /// downloaded `.p8`, named the way App Store Connect names them.
    static var privateKey: ImportedPrivateKey {
        ImportedPrivateKey(fileName: "AuthKey_\(keyID).p8", pem: P256.Signing.PrivateKey().pemRepresentation)
    }

    // MARK: - Accounts

    static let northpier = TeamAccount(id: keyID, name: "Northpier Studio", role: String(localized: "Admin"))
    static let brightline = TeamAccount(id: "Q7MZ3K8PLA", name: "Brightline Apps", role: String(localized: "App Manager"))
    static let accounts = [northpier, brightline]

    // MARK: - Apps

    typealias AppID = SampleApps.AppID

    static let apps = SampleApps.apps

    static var lumen: StoreApp { SampleApps.lumen }
}
#endif
