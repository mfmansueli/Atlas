//
//  WaysToPayAmount.swift
//  Atlas
//

import Foundation

/// Reads a price as people type it in any of the App Store's currencies:
/// "R$ 12,90", "1.234,50", "¥580", "3.99".
enum WaysToPayAmount {
    static func price(from text: String, currency: CurrencyFormat) -> Decimal? {
        let kept = text.filter { $0.isASCII && ($0.isNumber || $0 == "," || $0 == ".") }
        guard kept.contains(where: \.isNumber) else { return nil }
        guard let last = kept.lastIndex(where: { !$0.isNumber }) else { return decimal(kept) }
        let fraction = kept[kept.index(after: last)...]
        let whole = kept[..<last].filter(\.isNumber)
        // "5.800" yen or "1,234" dollars: the last separator groups.
        guard currency.decimals > 0, fraction.count <= currency.decimals else { return decimal(whole + fraction) }
        return decimal((whole.isEmpty ? "0" : whole) + "." + (fraction.isEmpty ? "0" : fraction))
    }

    private static func decimal(_ text: String) -> Decimal? {
        Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }
}
