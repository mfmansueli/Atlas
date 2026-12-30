//
//  PricingReadFailure.swift
//  Atlas
//

import Foundation

/// A product's prices that Apple's server failed to send, even after the
/// read was asked again (`AppStoreConnectReadRetry`). It belongs to that
/// product alone: its card (or its prices) says so with Try Again, the
/// other products still show, and no workspace banner repeats Apple's
/// "An unexpected error occurred on the server side…".
enum PricingReadFailure {
    /// Apple's server failed (5xx): the product says so itself.
    static func isProductFailure(_ error: any Error) -> Bool {
        (error as? AppStoreConnectError)?.isServerFailure ?? false
    }

    /// Reading it again may work: the server failed, or the Mac was offline.
    static func canTryAgain(_ error: any Error) -> Bool {
        isProductFailure(error) || error is URLError
    }

    /// "Couldn’t read Atlas Pro Yearly’s prices. App Store Connect had a
    /// problem on its side."
    static func text(productName: String) -> String {
        String(localized: "Apple couldn’t send \(productName)’s prices. Try again in a minute.")
    }
}
