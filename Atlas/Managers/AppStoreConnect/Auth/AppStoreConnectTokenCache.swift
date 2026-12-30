//
//  AppStoreConnectTokenCache.swift
//  Atlas
//

import CryptoKit
import Foundation
import Synchronization

/// The token each API key signed last, sent with every request until
/// shortly before it expires: "reuse the same signed token for multiple
/// requests until it expires" ("Generating Tokens for API Requests").
///
/// A token belongs to one whole key: its kind, IDs and private key, so two
/// keys never share one, nor a key and what replaced it under the same ID.
/// Kept in memory only, with a digest of the private key in its place.
final class AppStoreConnectTokenCache: Sendable {
    static let shared = AppStoreConnectTokenCache()

    /// How long before it expires a token is signed again. Apple reads its
    /// own clock: this leaves room for a Mac whose clock is a few minutes
    /// late, and for a request that waits before it goes.
    static let margin: TimeInterval = 5 * 60

    private let tokens = Mutex<[KeyIdentity: SignedToken]>([:])

    /// The key's token at `date`: the one it signed before, or a new one
    /// (`isNew`).
    func token(for credentials: AppStoreConnectCredentials, at date: Date) throws -> (value: String, isNew: Bool) {
        let key = KeyIdentity(credentials)
        return try tokens.withLock { tokens in
            if let kept = tokens[key], kept.isUsable(at: date) { return (kept.token, false) }
            // Forgets the others that ran out too, a removed key's among them.
            tokens = tokens.filter { $0.value.isUsable(at: date) }
            let token = try AppStoreConnectJWT.token(for: credentials, issuedAt: date)
            tokens[key] = SignedToken(token: token, issuedAt: date)
            return (token, true)
        }
    }

    /// Apple refused `token` (401): the key's next request signs another.
    func forget(_ token: String, of credentials: AppStoreConnectCredentials) {
        let key = KeyIdentity(credentials)
        tokens.withLock { tokens in
            // Another request may have signed a new one meanwhile.
            if tokens[key]?.token == token { tokens[key] = nil }
        }
    }

    private struct KeyIdentity: Hashable {
        let kind: AppStoreConnectKeyKind
        let issuerID: String
        let keyID: String
        let privateKey: SHA256.Digest

        init(_ credentials: AppStoreConnectCredentials) {
            kind = credentials.kind
            issuerID = credentials.issuerID
            keyID = credentials.keyID
            privateKey = SHA256.hash(data: Data(credentials.privateKeyPEM.utf8))
        }
    }

    private struct SignedToken {
        let token: String
        let issuedAt: Date

        /// Not when the clock went back since: it would say it's from later.
        func isUsable(at date: Date) -> Bool {
            let age = date.timeIntervalSince(issuedAt)
            return age >= 0 && age < AppStoreConnectJWT.lifetime - AppStoreConnectTokenCache.margin
        }
    }
}
