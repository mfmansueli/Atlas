//
//  ScreenshotsPreviewButton.swift
//  Atlas
//

import SwiftUI

/// Preview (eye) in Screenshots' row (board 93A): the App Store page in a
/// sheet. While the sheet is open the button looks chosen, in the accent's
/// tint.
struct ScreenshotsPreviewButton: View {
    @Bindable var viewModel: ScreenshotsViewModel
    /// False under 940 pt: the eye alone.
    let showsName: Bool

    var body: some View {
        let isOn = viewModel.viewState.isPreviewPresented
        let title = String(localized: "Preview", comment: "kind:button · Screenshots' row, opens the App Store page in a sheet")
        let tooltip = String(localized: "Preview on the App Store", comment: "kind:tooltip · Preview on Screenshots' row")
        Button {
            viewModel.viewState.isPreviewPresented = true
        } label: {
            if showsName {
                Label(title, systemImage: "eye")
            } else {
                Label(title, systemImage: "eye")
                    .labelStyle(.iconOnly)
            }
        }
        .secondaryButton()
        .tint(isOn ? Palette.accent : nil)
        .fixedSize()
        .help(tooltip)
        .accessibilityLabel(Text(tooltip))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("screenshots.page.preview")
    }
}
