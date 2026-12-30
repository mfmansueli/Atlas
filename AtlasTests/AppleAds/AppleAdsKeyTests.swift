//
//  AppleAdsKeyTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// The key pair and the client secret signed with it.
@Suite("Apple Ads key")
struct AppleAdsKeyTests {
    @Test func thePublicHalfIsWhatAppleAsksFor() throws {
        let key = AppleAdsKey()
        #expect(key.publicPEM.hasPrefix("-----BEGIN PUBLIC KEY-----"))
        #expect(key.publicPEM.hasSuffix("-----END PUBLIC KEY-----"))
        #expect(!key.publicPEM.contains("PRIVATE"))
        #expect(try P256.Signing.PublicKey(pemRepresentation: key.publicPEM).rawRepresentation.count == 64)
        #expect(AppleAdsKey().publicPEM != key.publicPEM)
    }

    @Test func theSavedHalfGivesTheSamePair() {
        let key = AppleAdsKey()
        #expect(AppleAdsKey(privatePEM: key.privatePEM) == key)
        #expect(AppleAdsKey(privatePEM: "nothing") == nil)
        #expect(AppleAdsKey(privatePEM: key.publicPEM) == nil)
    }

    /// Whatever prints it, a log, a failed test, a debugger, shows no key.
    @Test func printingItShowsNeitherHalf() {
        let connection = AppleAdsFixtures.connection()
        let key = connection.credentials.key
        var dumped = ""
        dump(connection, to: &dumped)
        for text in ["\(key)", String(reflecting: key), "\(connection)", String(reflecting: connection), dumped] {
            #expect(!text.contains("PRIVATE KEY"))
            #expect(!text.contains("PUBLIC KEY"))
        }
    }

    @Test func theClientSecretIsSignedForAppleAndShort() throws {
        let key = AppleAdsKey()
        let issued = Date(timeIntervalSince1970: 1_800_000_000)
        let token = try AppleAdsClientSecret.token(for: AppleAdsFixtures.credentials(key), issuedAt: issued)
        let parts = token.split(separator: ".").map(String.init)
        #expect(parts.count == 3)
        let header = try json(parts[0]), claims = try json(parts[1])
        #expect(header["alg"] as? String == "ES256")
        #expect(header["kid"] as? String == "key-1")
        #expect(claims["iss"] as? String == "SEARCHADS.team")
        #expect(claims["sub"] as? String == "SEARCHADS.client")
        #expect(claims["aud"] as? String == "https://appleid.apple.com")
        #expect(claims["iat"] as? Int == 1_800_000_000)
        #expect(claims["exp"] as? Int == 1_800_000_600)
        let signature = try P256.Signing.ECDSASignature(rawRepresentation: #require(Data(base64URL: parts[2])))
        let publicKey = try P256.Signing.PublicKey(pemRepresentation: key.publicPEM)
        #expect(publicKey.isValidSignature(signature, for: Data("\(parts[0]).\(parts[1])".utf8)))
    }

    private func json(_ part: String) throws -> [String: Any] {
        let data = try #require(Data(base64URL: part))
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

private extension Data {
    init?(base64URL text: String) {
        let base64 = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        self.init(base64Encoded: base64 + String(repeating: "=", count: (4 - base64.count % 4) % 4))
    }
}
