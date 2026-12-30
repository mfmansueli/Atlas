//
//  RetentionPushError.swift
//  Atlas
//

import Foundation

/// Why a retention step of a push failed, in words for its row in Review &
/// Push.
enum RetentionPushError: LocalizedError, Hashable {
    /// Apple's reference data has no retention placement group for the size.
    case noPlacementGroup(width: Int, height: Int)
    /// The subscription has no price point at the offer's price.
    case noPricePoint(price: Decimal, nearest: [Decimal])
    /// This connection can't upload to the Asset Library.
    case cannotUpload
    case imageMissing(fileName: String)
    case imageRefused(state: String, details: String?)
    case imageTimedOut

    var errorDescription: String? {
        switch self {
        case let .noPlacementGroup(width, height):
            String(
                localized: "Apple takes no retention image of \(width) × \(height). Choose one of 3840 × 2160 or 5244 × 2950.",
                comment: "kind:error"
            )
        case let .noPricePoint(price, nearest):
            Self.noPricePointText(price: price, nearest: nearest)
        case .cannotUpload:
            String(localized: "The image can’t be added to the Asset Library from here.")
        case let .imageMissing(fileName):
            String(localized: "\(fileName) isn’t on this Mac anymore. Choose the image again.")
        case let .imageRefused(state, details):
            AppleErrorCopy(
                summary: String(localized: "Apple refused the image. Choose another one.", comment: "kind:error · a retention message’s image"),
                details: details ?? state
            ).text
        case .imageTimedOut:
            String(localized: "Apple is still processing the image. Push again in a few minutes.")
        }
    }

    private static func noPricePointText(price: Decimal, nearest: [Decimal]) -> String {
        let amount = CurrencyFormat.usd.format(price)
        guard !nearest.isEmpty else { return String(localized: "Apple has no price of \(amount) for this subscription.") }
        let others = nearest.map { CurrencyFormat.usd.format($0) }.formatted(.list(type: .or))
        return String(localized: "Apple has no price of \(amount) for this subscription; the nearest are \(others).")
    }
}
