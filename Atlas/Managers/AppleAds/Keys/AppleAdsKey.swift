//
//  AppleAdsKey.swift
//  Atlas
//

import CryptoKit
import Foundation

/// The key pair Atlas makes for Apple Ads on this Mac (P-256, which Apple's
/// guide asks for). The public half is copied and pasted in Apple Ads; the
/// private half signs here and only goes to the Keychain, so printing one,
/// or anything that has one, shows neither.
/// https://developer.apple.com/documentation/apple-ads-platform-api/implementing-oauth-for-the-apple-ads-platform-api
struct AppleAdsKey: Hashable, Sendable {
    /// For the Keychain only.
    let privatePEM: String
    /// With its begin and end lines, as Apple asks for it.
    let publicPEM: String

    /// A new pair.
    init() {
        let key = P256.Signing.PrivateKey()
        privatePEM = key.pemRepresentation
        publicPEM = key.publicKey.pemRepresentation
    }

    /// A pair kept earlier; nil when the text isn't one.
    init?(privatePEM: String) {
        guard let key = try? P256.Signing.PrivateKey(pemRepresentation: privatePEM) else { return nil }
        self.privatePEM = privatePEM
        publicPEM = key.publicKey.pemRepresentation
    }

    /// The raw 64-byte signature a JWT wants, not DER.
    func signature(for data: Data) throws -> Data {
        guard let key = try? P256.Signing.PrivateKey(pemRepresentation: privatePEM) else { throw AppleAdsError.refused(details: nil) }
        return try key.signature(for: data).rawRepresentation
    }
}

extension AppleAdsKey: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
    var description: String { "AppleAdsKey" }
    var debugDescription: String { description }
    var customMirror: Mirror { Mirror(self, children: [:]) }
}
