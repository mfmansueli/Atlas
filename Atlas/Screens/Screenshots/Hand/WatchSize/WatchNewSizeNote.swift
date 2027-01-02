//
//  WatchNewSizeNote.swift
//  Atlas
//

import SwiftUI

/// The page after Apple Watch's size changed (README-DS §33): which size is
/// new, that the old set comes off with the push, and Keep the Old Size.
struct WatchNewSizeNote: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let change: WatchSizeChange

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text(change.title)
                    .atlasTextStyle(.headline)
                    .monospacedDigit()
                Text(change.detail)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(String(localized: "Keep the Old Size", comment: "kind:button · takes back the new Apple Watch screenshots")) {
                Task { await viewModel.keepOldWatchSize() }
            }
            .secondaryButton()
            .buttonBorderShape(.capsule)
            .fixedSize()
            .accessibilityIdentifier("screenshots.watchSize.keepOld")
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.watchSize.note")
    }
}
