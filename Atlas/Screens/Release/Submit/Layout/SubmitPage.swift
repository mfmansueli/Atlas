//
//  SubmitPage.swift
//  Atlas
//

import SwiftUI

/// A page of the Submit sheet: its title and sentence, what's in it, and a
/// footer with one fact on the left and the buttons on the right.
struct SubmitPage<Content: View, Buttons: View>: View {
    let title: String
    let sentence: String
    var footer = ""
    @ViewBuilder var content: () -> Content
    @ViewBuilder var buttons: () -> Buttons

    @Environment(\.submitSheetMaxHeight) private var maxHeight
    @AccessibilityFocusState private var isOnTitle: Bool

    var body: some View {
        SubmitSheetLayout(maxHeight: maxHeight) {
            header
            ScrollView {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Spacing.xxLarge)
                    .padding(.bottom, Spacing.large)
            }
            .scrollBounceBehavior(.basedOnSize)
            bottom
        }
        .onAppear { isOnTitle = true }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title)
                .atlasTextStyle(.title2)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($isOnTitle)
                .accessibilityIdentifier("submit.title")
            Text(sentence)
                .atlasTextStyle(.body)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("submit.sentence")
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.xxLarge)
        .padding(.top, Spacing.xxLarge)
        .padding(.bottom, Spacing.large)
    }

    private var bottom: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: Spacing.small) {
                Text(footer)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityHidden(footer.isEmpty)
                    .accessibilityIdentifier("submit.footer")
                buttons()
                    .fixedSize()
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
        }
    }
}
