//
//  VerdictPill.swift
//  Atlas
//

import SwiftUI

/// A result's verdict (README-DS §18.4): the word in its pill (Better ok
/// · Worse warn · Same neutral · Too early neutral · Waiting to go live
/// accent), and how sure beside it when the reading has one. Never colour
/// only. VoiceOver reads “Worse, Not very sure”.
struct VerdictPill: View {
    let verdict: Verdict
    var howSure: HowSure?
    /// The how-sure tooltip's second line.
    var howSureDetail: String?

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            Pill(text: verdict.word, style: verdict.pillStyle)
            if let howSure {
                HowSureLabel(confidence: howSure, detail: howSureDetail)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.accessibilityText(verdict: verdict, howSure: howSure)))
        .accessibilityIdentifier("verdict.pill")
    }

    /// “Better, Fairly sure”, or the word alone.
    static func accessibilityText(verdict: Verdict, howSure: HowSure?) -> String {
        guard let howSure else { return verdict.word }
        return "\(verdict.word), \(howSure.word)"
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.small) {
        VerdictPill(verdict: .better, howSure: .sure)
        VerdictPill(verdict: .worse, howSure: .notVerySure)
        VerdictPill(verdict: .same, howSure: .fairlySure)
        VerdictPill(verdict: .tooEarly)
        VerdictPill(verdict: .waitingToGoLive)
    }
    .padding()
}
