//
//  AnalyticsText.swift
//  Atlas
//

import Foundation

/// How Analytics writes numbers: grouped counts, one-decimal rates,
/// percentage points and day ranges. Always as the person's region writes
/// them (README-DS §9): "2,715" and "Dec 3" in the United States, "2.715"
/// and "3 Dec" in Italy. The rest of the app writes its counts and days
/// with these, so one screen never mixes two ways.
enum AnalyticsText {
    /// "184,200".
    static func count(_ value: Int) -> String {
        value.formatted(.number.grouping(.automatic))
    }

    /// "1,000", for a rate per thousand: never written into a sentence.
    static var thousand: String { count(1000) }

    /// "5.4%".
    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(1)))
    }

    /// "80%".
    static func wholePercent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)))
    }

    /// "3.2×".
    static func times(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(1))))×"
    }

    /// "4.1", a rate per 1,000.
    static func perThousand(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    /// "+0.4 pt" or "−1.2 pt".
    static func points(_ points: Double) -> String {
        let sign = points >= 0 ? "+" : "−"
        return String(localized: "\(sign)\(abs(points).formatted(.number.precision(.fractionLength(1)))) pt")
    }

    /// A count's change against an earlier one: "+7%", "−5%", or nil
    /// without something to divide by.
    static func change(_ value: Int?, from previous: Int?) -> String? {
        guard let value, let previous, previous > 0 else { return nil }
        let percent = (Double(value - previous) / Double(previous) * 100).rounded()
        let sign = percent >= 0 ? "+" : "−"
        return "\(sign)\(Int(abs(percent)))%"
    }

    /// "fewer than 1 in 10": an upper bound under one half, as "1 in N" with
    /// N rounded down (so the words stay true).
    static func fewerThan(_ bound: Double, startsSentence: Bool = false) -> String {
        let whole = Int((1 / max(bound, 1e-9)).rounded(.down))
        let step = whole > 1000 ? 100 : whole > 100 ? 10 : whole > 10 ? 5 : 1
        let denominator = count(max(2, whole / step * step))
        return startsSentence
            ? String(localized: "Fewer than 1 in \(denominator)", comment: "kind:label · an upper bound of a small rate, e.g. 0 of 24, on its own")
            : String(localized: "fewer than 1 in \(denominator)", comment: "kind:label · an upper bound of a small rate, e.g. 0 of 24")
    }

    /// "184,200 against 171,900 before": two counts, when their change
    /// could be chance.
    static func against(_ value: String, before: String) -> String {
        String(localized: "\(value) against \(before) before", comment: "kind:label · a count against the previous period's, when the change could be chance")
    }

    /// "$4,920", in US dollars.
    static func dollars(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    /// "Nov 9".
    static func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day())
    }

    /// When something last happened, against `now`: "today at 15:04",
    /// "yesterday at 08:12" or "Nov 9 at 08:12", in the Mac's time zone.
    static func moment(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today at \(time)") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "yesterday at \(time)")
        }
        return String(localized: "\(date.formatted(.dateTime.month(.abbreviated).day())) at \(time)")
    }

    /// "Oct 13–Nov 9". Foundation's own range style goes by the language
    /// alone ("Dec 3–30" beside "3 Dec" on a Mac in English and Italy), so
    /// each day is written by itself.
    static func range(_ start: Date, _ end: Date) -> String {
        "\(day(start))–\(day(end))"
    }
}
