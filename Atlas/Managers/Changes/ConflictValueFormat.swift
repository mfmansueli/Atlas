//
//  ConflictValueFormat.swift
//  Atlas
//

import Foundation

/// How a `ConflictCheck` turns the raw value it read into what the review
/// row shows: text as it is, a decimal price in a currency, a date, how a
/// version is released, or where people subscribe.
enum ConflictValueFormat: Hashable, Codable, Sendable {
    case text
    /// `customerPrice` strings like "199.9", shown as e.g. "R$ 199,90".
    case currency(code: String, localeIdentifier: String)
    /// An ISO 8601 date and time (an event's `publishStart`), compared by
    /// the moment it names: `…T00:00:00Z` and `…T00:00:00.000Z` match.
    case date
    /// A version's `releaseType`, shown as App Information names it.
    case releaseOption
    /// `streamlinedPurchasingEnabled`, read as "1" or "0".
    case streamlinedPurchasing

    func display(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return String(localized: "Empty") }
        switch self {
        case .text:
            return raw
        case let .currency(code, localeIdentifier):
            guard let amount = Decimal(string: raw, locale: Locale(identifier: "en_US_POSIX")) else { return raw }
            return amount.formatted(.currency(code: code).locale(Locale(identifier: localeIdentifier)))
        case .date:
            return AppStoreConnectDate.date(raw).map { InAppEventDateText.current.date($0) } ?? raw
        case .releaseOption:
            return ReleaseOption(rawValue: raw)?.title ?? raw
        case .streamlinedPurchasing:
            return AppInformationChangeBuilder.streamlinedPurchasingText(raw == "1")
        }
    }
}
