//
//  ScreenshotsMoreMenu.swift
//  Atlas
//

import SwiftUI

/// More (⋯) at the end of Screenshots' row: the views behind the page,
/// the App Store preview with Autopilot, Sets, Template, Captions and
/// Captures, which the old header's More menu held before board 93A.
struct ScreenshotsMoreMenu: View {
    @Bindable var viewModel: ScreenshotsViewModel

    var body: some View {
        let title = String(localized: "More", comment: "kind:button · Screenshots' row, the Sets, Template, Captions and Captures views")
        Menu {
            Button(String(localized: "App Store Preview & Autopilot", comment: "kind:menu · Screenshots' More menu")) { viewModel.tab = .preview }
            Divider()
            ForEach(ScreenshotsTab.allCases.filter { $0 != .preview }) { tab in
                Button(tab.title) { viewModel.tab = tab }
            }
        } label: {
            Label(title, systemImage: "ellipsis")
                .labelStyle(.iconOnly)
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .help(String(localized: "Sets, the template, captions and captures", comment: "kind:tooltip · Screenshots' More menu"))
        .accessibilityLabel(Text(title))
        .accessibilityIdentifier("screenshots.page.more")
    }
}
