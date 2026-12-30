//
//  WordCountCell.swift
//  Atlas
//

import SwiftUI

/// "9 of 10 apps", or where the answer is: a grey line while it's read,
/// "Waiting", or "No answer". The second count says "—" when there's none.
struct WordCountCell: View {
    let reading: WordReading
    let count: (WordFacts) -> Int
    /// The first count says why there's no number; the next ones a dash.
    var saysWhy = false

    var body: some View {
        switch reading {
        case .reading:
            SkeletonBlock(width: Metrics.popularityColumnMinWidth / 2, height: Metrics.skeletonCaptionLine, cornerRadius: Radius.flag)
        case .waiting:
            quiet(saysWhy ? String(localized: "Waiting", comment: "kind:status · Check Words, a word that waits for its turn") : nil)
        case .failed:
            quiet(saysWhy ? String(localized: "No answer", comment: "kind:status · Check Words, a word whose search failed") : nil)
        case let .read(facts):
            if facts.total == 0 {
                quiet(saysWhy ? String(localized: "No apps", comment: "kind:status · Check Words, Apple shows no app for the word") : nil)
            } else {
                Text("\(count(facts)) of \(facts.total) apps", comment: "kind:metric-label · Check Words, how many of the apps Apple shows")
                    .monospacedDigit()
            }
        }
    }

    private func quiet(_ text: String?) -> some View {
        Text(verbatim: text ?? "—")
            .foregroundStyle(Palette.label2)
    }
}
