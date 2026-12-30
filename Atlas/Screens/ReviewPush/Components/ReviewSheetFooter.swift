//
//  ReviewSheetFooter.swift
//  Atlas
//

import SwiftUI

/// The bottom of Review & Push, before, during and after a push: what's
/// left to say in a sentence, and the buttons. All on one row while it
/// fits, the sentence wrapping in what the buttons leave; with longer words
/// it goes above them, so no button is ever cut.
struct ReviewSheetFooter<Leading: View, Sentence: View, Buttons: View>: View {
    /// On one row: beside the buttons, or at the start.
    var sentenceAlignment: Alignment = .trailing
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var sentence: () -> Sentence
    @ViewBuilder var buttons: () -> Buttons

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row { $0.frame(maxWidth: .infinity, alignment: sentenceAlignment) }
            row {
                $0.frame(
                    minWidth: Metrics.reviewSheetTextMinWidth, idealWidth: Metrics.reviewSheetTextMinWidth, maxWidth: .infinity,
                    alignment: sentenceAlignment
                )
            }
            VStack(alignment: .leading, spacing: Spacing.small) {
                sentence()
                    .fixedSize(horizontal: false, vertical: true)
                WrappingRow {
                    leading()
                    WrappingRow { buttons() }
                        .growsInRow(alignment: .trailing)
                }
            }
        }
        .buttonBorderShape(.capsule)
    }

    private func row(sized: (HStack<Sentence>) -> some View) -> some View {
        HStack(spacing: Spacing.small) {
            leading()
                .fixedSize()
            sized(HStack(spacing: Spacing.small) { sentence() })
            buttons()
                .fixedSize()
        }
    }
}

#Preview {
    ReviewSheetFooter {
        Button("Discard All") {}
    } sentence: {
        Text(verbatim: "~28 requests · about 1 min")
    } buttons: {
        Button("Cancel") {}
        Button("Push Selected") {}
    }
    .frame(width: 420)
    .padding()
}
