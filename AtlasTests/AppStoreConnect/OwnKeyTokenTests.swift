//
//  OwnKeyTokenTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// An individual key (README-DS §27.2): its token says who it is with
/// `sub`, not `iss`, and keys saved before there were two kinds stay team
/// keys.
@Suite("Own key token")
struct OwnKeyTokenTests {
    private let issuedAt = Date(timeIntervalSince1970: 1_800_000_000)

    private func credentials(_ kind: AppStoreConnectKeyKind) -> AppStoreConnectCredentials {
        var credentials = TestKeys.credentials()
        credentials.kind = kind
        if kind == .individual { credentials.issuerID = "" }
        return credentials
    }

    private func claims(_ kind: AppStoreConnectKeyKind) throws -> [String: Any] {
        let token = try AppStoreConnectJWT.token(for: credentials(kind), issuedAt: issuedAt)
        let data = try #require(TestKeys.decodeSegment(token.split(separator: ".")[1]))
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func anOwnKeySaysUserAndNoIssuer() throws {
        let claims = try claims(.individual)
        #expect(claims["sub"] as? String == "user")
        #expect(claims["iss"] == nil)
        #expect(claims["aud"] as? String == "appstoreconnect-v1")
        #expect(claims["exp"] as? Int == 1_800_000_000 + 15 * 60)
    }

    @Test func aTeamKeySaysItsIssuerAndNoSubject() throws {
        let claims = try claims(.team)
        #expect(claims["iss"] as? String == TestKeys.issuerID)
        #expect(claims["sub"] == nil)
    }

    @Test func savedKeysWithoutAKindAreTeamKeys() throws {
        let saved = #"{"issuerID":"\#(TestKeys.issuerID)","keyID":"2X9R4HXF34","privateKeyPEM":"pem","teamName":"Northpier Studio"}"#
        let decoded = try JSONDecoder().decode(AppStoreConnectCredentials.self, from: Data(saved.utf8))
        #expect(decoded.kind == .team)
        #expect(decoded.teamName == "Northpier Studio")
        #expect(decoded.issuerID == TestKeys.issuerID)
    }

    @Test(arguments: AppStoreConnectKeyKind.allCases)
    func theKindIsKeptWithTheKey(kind: AppStoreConnectKeyKind) throws {
        let original = credentials(kind)
        #expect(try JSONDecoder().decode(AppStoreConnectCredentials.self, from: JSONEncoder().encode(original)) == original)
    }

    @Test func theFormNeedsNoIssuerForAnOwnKey() throws {
        let pem = P256.Signing.PrivateKey().pemRepresentation
        #expect(CredentialsValidator.credentials(issuerID: "", keyID: TestKeys.keyID, privateKeyPEM: pem) == nil)
        let own = try #require(CredentialsValidator.credentials(kind: .individual, issuerID: "typed before", keyID: "2x9r4hxf34", privateKeyPEM: pem))
        #expect(own.kind == .individual)
        #expect(own.issuerID.isEmpty)
        #expect(own.keyID == "2X9R4HXF34")
    }
}
