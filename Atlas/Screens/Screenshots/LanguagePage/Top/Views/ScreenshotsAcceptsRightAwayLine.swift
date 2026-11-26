//
//  ScreenshotsAcceptsRightAwayLine.swift
//  Atlas
//

import SwiftUI

/// Under the top of Screenshots while "Don't ask again" is on and captions
/// wait: Accept All Languages accepts at once, with Ask First to see them
/// again.
struct ScreenshotsAcceptsRightAwayLine: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @Environment(AppPreferences.self) private var preferences

    var body: some View {
        HStack(spacing: Spacing.small) {
            Pill(text: String(localized: "Accepts right away", comment: "kind:pill · Accept All Languages doesn't ask first"), style: .accent)
                .fixedSize()
            Text(
                "Accept All Languages doesn’t show the suggestions first. You can undo each time.",
                comment: "kind:caption · Screenshots, Accept All Languages accepts at once"
            )
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .lineLimit(1)
            Button(String(localized: "Ask First", comment: "kind:button · Accept All Languages shows the suggestions first again")) {
                preferences.acceptsAllWithoutAsking = false
                viewModel.captionToast = ToastMessage(text: String(localized: "Accept All Languages shows the suggestions first again."))
            }
            .plainButton()
            .atlasTextStyle(.subheadline)
            .accessibilityIdentifier("screenshots.top.askFirst")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.top.acceptsRightAway")
    }
}
