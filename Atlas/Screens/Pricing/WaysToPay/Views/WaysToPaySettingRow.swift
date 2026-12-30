//
//  WaysToPaySettingRow.swift
//  Atlas
//

import SwiftUI

/// One setting inside a card being edited: its name, what it is now, and
/// the button that changes it.
struct WaysToPaySettingRow<Action: View>: View {
    let title: String
    let detail: String
    @ViewBuilder var action: () -> Action

    var body: some View {
        VStack(spacing: Spacing.small) {
            HStack(spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(title)
                        .atlasTextStyle(.headline)
                    Text(detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                action()
                    .fixedSize()
            }
            Divider()
        }
    }
}
