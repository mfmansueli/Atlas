//
//  SectionHeader.swift
//  Atlas
//

import SwiftUI

/// The top of a section's page, under the toolbar that names it (board
/// 57, board 88): one sentence about what it changes on the App Store,
/// and the page's own controls on the right. Under the sentence a second
/// line: the page's `detail` when given (App Information's "19
/// suggestions · about 10 min", Analytics' range and "Data through Nov
/// 9"), else the section's summary line when something waits
/// (`\.sectionSummary`). The section's title and state are in the
/// toolbar, not here. In a narrow window, or with longer words, the
/// controls go under the text rather than cut it or widen the page.
struct SectionHeader<Detail: View, Trailing: View>: View {
    let subtitle: String
    @ViewBuilder var detail: () -> Detail
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        WrappingRow {
            VStack(alignment: .leading, spacing: 1) {
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("section.description")
                if Detail.self == EmptyView.self {
                    SectionSummaryLine()
                } else {
                    detail()
                }
            }
            .padding(.trailing, Spacing.small)
            .growsInRow(minWidth: Metrics.sectionHeaderTextMinWidth)
            // One child, so the controls go under the text together.
            WrappingRow { trailing() }
        }
        .frame(minHeight: 32)
    }
}

extension SectionHeader where Detail == EmptyView {
    /// The sentence over the section's summary line.
    init(subtitle: String, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.init(subtitle: subtitle, detail: { EmptyView() }, trailing: trailing)
    }
}

#Preview {
    SectionHeader(subtitle: "The words on Lumen’s App Store page and in search, in every language.") {
        Button("Translate Missing…") {}
    }
    .padding()
    .frame(width: 720)
}
