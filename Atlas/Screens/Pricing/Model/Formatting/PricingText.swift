//
//  PricingText.swift
//  Atlas
//

import Foundation

/// Small formatters for the engine's generated text (reason lines,
/// breakdown steps, results). Counts, rates and days are written by the
/// person's region, as in Analytics (README-DS §9); only prices keep their
/// country's way (`CurrencyFormat`). Tests compare with these, not with a
/// written number.
enum PricingText {
    /// `4800` → "4,800".
    static func grouped(_ number: Int) -> String {
        AnalyticsText.count(number)
    }

    /// A fraction as a percent with fixed decimals, halves rounded up:
    /// `0.00646` → "0.65%".
    static func percent(_ fraction: Double, places: Int = 2) -> String {
        let rounded = Decimal(exactly: fraction * 100).rounded(scale: places) / 100
        return rounded.formatted(.percent.precision(.fractionLength(places)))
    }

    /// A "feels like" ratio to one decimal, halves rounded up: `1.9996` →
    /// `"2.0×"`.
    static func ratio(_ value: Decimal) -> String {
        value.text(1) + "×"
    }

    /// `"Jul 14, 2026"`, in GMT so a date doesn't shift with the Mac's zone.
    static func date(_ date: Date) -> String {
        date.formatted(dateStyle)
    }

    /// A signed whole percent from a ratio's change, rounded like
    /// JavaScript's `Math.round` (halves up): `0.5 - 1` → `"−50%"`,
    /// `+18%`, `0%`. The minus is U+2212.
    static func signedPercent(_ percent: Int) -> String {
        let sign = percent > 0 ? "+" : percent < 0 ? "−" : ""
        return sign + "\(abs(percent))%"
    }

    private static let dateStyle = Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: .gmt)
}
