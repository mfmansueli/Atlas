//
//  MetricTile.swift
//  Atlas
//

import SwiftUI

/// A number card for Results (README-DS §18.7, board 101): the label in
/// Callout label2, the value in Title 1 (Title 2 when it's words, like
/// “Under 1 in 10”), a hint in Subheadline label2, then the verdict with
/// how sure. Never “0%” for a small count: pass a bound as words with the
/// verdict `.tooFew`. At least 170 wide, so tiles share a row.
struct MetricTile: View {
    let label: String
    let value: String
    var hint: String?
    var verdict: Verdict?
    var howSure: HowSure?
    /// The value is words (a bound), so it takes Title 2.
    var valueIsWords = false

    var body: some View {
        Card(padding: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(label)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(value)
                    .atlasTextStyle(valueIsWords ? .title2 : .title1)
                    .monospacedDigit()
                    .lineLimit(2)
                    .accessibilityIdentifier("metricTile.value")
                if let hint {
                    Text(hint)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let verdict {
                    VerdictPill(verdict: verdict, howSure: howSure)
                        .padding(.top, Spacing.xxSmall)
                }
            }
        }
        .frame(minWidth: Metrics.metricTileMinWidth)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.accessibilityText(label: label, value: value, verdict: verdict, howSure: howSure)))
    }

    /// “Trial starts per download, under 1 in 10, not very sure”.
    static func accessibilityText(label: String, value: String, verdict: Verdict?, howSure: HowSure?) -> String {
        var parts = [label, value]
        if let verdict { parts.append(verdict.word) }
        if let howSure { parts.append(howSure.word) }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    HStack(alignment: .top) {
        MetricTile(label: "Trial starts per download", value: "13.2%", hint: "412 of 3,120", verdict: .better, howSure: .sure)
        MetricTile(
            label: "Trial starts per download", value: "Under 1 in 10", hint: "0 of 24", verdict: .tooFew, howSure: .notVerySure,
            valueIsWords: true
        )
    }
    .padding()
    .frame(width: 460)
}
