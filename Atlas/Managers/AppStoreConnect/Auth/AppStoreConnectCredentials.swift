//
//  AppStoreConnectCredentials.swift
//  Atlas
//

import Foundation

/// An API key from App Store Connect: a team's (Users and Access →
/// Integrations → App Store Connect API) or one person's own (their
/// profile → Individual API Key). The private key is the
/// `AuthKey_<KEYID>.p8` file Apple lets you download once; it never leaves
/// this Mac: requests are signed with it locally (`AppStoreConnectJWT`).
struct AppStoreConnectCredentials: Codable, Hashable, Sendable {
    /// The team's issuer ID, a UUID shown above the keys list. Empty for
    /// an individual key, which has none.
    var issuerID: String
    /// The key's 10-character ID, e.g. `2X9R4HXF34`.
    var keyID: String
    /// The `.p8` file's contents: a PKCS#8 PEM P-256 private key.
    var privateKeyPEM: String
    /// What the person calls this team. Nil shows the name App Store Connect
    /// gives it (`AppSession.teamNames`), or a default.
    var teamName: String?
    /// Keys saved before there were two kinds are team keys.
    var kind: AppStoreConnectKeyKind = .team
}

extension AppStoreConnectCredentials {
    /// Reads keys saved by earlier versions, which say nothing about the
    /// kind.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            issuerID: container.decodeIfPresent(String.self, forKey: .issuerID) ?? "",
            keyID: container.decode(String.self, forKey: .keyID),
            privateKeyPEM: container.decode(String.self, forKey: .privateKeyPEM),
            teamName: container.decodeIfPresent(String.self, forKey: .teamName),
            kind: container.decodeIfPresent(AppStoreConnectKeyKind.self, forKey: .kind) ?? .team
        )
    }
}
