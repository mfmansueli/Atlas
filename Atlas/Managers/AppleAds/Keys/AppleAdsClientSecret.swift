//
//  AppleAdsClientSecret.swift
//  Atlas
//

import Foundation

/// The client secret Apple's token request wants: a JWT signed with the
/// private key (ES256), naming the team, the client and the key. Apple
/// takes one for up to 180 days; Atlas signs a new one for each token
/// instead, good for a few minutes, so none is worth keeping.
enum AppleAdsClientSecret {
    static let audience = "https://appleid.apple.com"
    static let lifetime: TimeInterval = 10 * 60

    static func token(for credentials: AppleAdsCredentials, issuedAt: Date) throws -> String {
        let issued = Int(issuedAt.timeIntervalSince1970)
        let claims = Claims(
            iss: credentials.ids.teamID, sub: credentials.ids.clientID, aud: audience, iat: issued, exp: issued + Int(lifetime)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let input = try [encoder.encode(Header(kid: credentials.ids.keyID)), encoder.encode(claims)]
            .map { $0.base64URLEncodedString() }
            .joined(separator: ".")
        return try input + "." + credentials.key.signature(for: Data(input.utf8)).base64URLEncodedString()
    }

    private struct Header: Encodable {
        var alg = "ES256"
        var kid: String
    }

    private struct Claims: Encodable {
        var iss: String
        var sub: String
        var aud: String
        var iat: Int
        var exp: Int
    }
}
