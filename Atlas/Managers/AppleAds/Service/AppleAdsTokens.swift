//
//  AppleAdsTokens.swift
//  Atlas
//

import Foundation

/// The access token in use, in memory only: Apple gives one for an hour.
actor AppleAdsTokens {
    /// Dropped this long before Apple would.
    static let margin: TimeInterval = 60
    /// Apple's own number, when an answer has none.
    static let usualLifetime: TimeInterval = 3600

    private var kept: (credentials: AppleAdsCredentials, token: String, expires: Date)?

    func token(for credentials: AppleAdsCredentials, at date: Date) -> String? {
        guard let kept, kept.credentials == credentials, kept.expires > date else { return nil }
        return kept.token
    }

    func keep(_ token: AppleAdsAnswer.Token, for credentials: AppleAdsCredentials, at date: Date) {
        kept = (credentials, token.accessToken, date.addingTimeInterval((token.expiresIn ?? Self.usualLifetime) - Self.margin))
    }

    func forget() {
        kept = nil
    }
}
