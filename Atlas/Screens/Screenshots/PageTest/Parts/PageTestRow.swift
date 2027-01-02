//
//  PageTestRow.swift
//  Atlas
//

import SwiftUI

/// One line of the page test's card: what it is, how it's set, and the
/// button that changes it.
struct PageTestRow<Action: View>: View {
    let title: String
    let detail: String
    var isLast = false
    @ViewBuilder var action: () -> Action

    var body: some View {
        VStack(spacing: 0) {
            WrappingRow(spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(title)
                        .atlasTextStyle(.headline)
                    Text(detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                .accessibilityElement(children: .combine)
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
                action()
            }
            .padding(.horizontal, Spacing.large)
            .padding(.vertical, Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !isLast { Divider().padding(.leading, Spacing.large) }
        }
        .accessibilityElement(children: .contain)
    }
}

extension PageTestRow where Action == EmptyView {
    init(title: String, detail: String, isLast: Bool = false) {
        self.init(title: title, detail: detail, isLast: isLast) { EmptyView() }
    }
}
