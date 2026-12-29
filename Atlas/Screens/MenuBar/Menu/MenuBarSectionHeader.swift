//
//  MenuBarSectionHeader.swift
//  Atlas
//

import SwiftUI

/// A group's title in the menu bar's menu: "Running now", "Needs you",
/// "Next up · 10 things".
struct MenuBarSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .atlasTextStyle(.subheadline)
            .fontWeight(.semibold)
            .foregroundStyle(Palette.label2)
            .padding(.horizontal, Metrics.menuBarRowInset)
            .padding(.top, Spacing.small)
            .padding(.bottom, Spacing.xxSmall)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    MenuBarSectionHeader(title: "Next up · 10 things")
}
