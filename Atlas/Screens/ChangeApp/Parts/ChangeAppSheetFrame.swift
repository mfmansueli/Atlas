//
//  ChangeAppSheetFrame.swift
//  Atlas
//

import SwiftUI

/// Every Change the App… sheet's frame (board 100): the title (Title
/// Case) and its line, the content, then the plain action on the leading
/// edge and the sheet's buttons on the trailing one, 540 pt wide.
struct ChangeAppSheetFrame<Content: View, Leading: View, Trailing: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("changeApp.title")
                Text(subtitle)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("changeApp.subtitle")
            }
            content()
            HStack(spacing: Spacing.small) {
                leading()
                Spacer()
                trailing()
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.changeAppSheet)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("changeApp.sheet")
    }
}
