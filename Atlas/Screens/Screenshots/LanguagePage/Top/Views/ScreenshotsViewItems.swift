//
//  ScreenshotsViewItems.swift
//  Atlas
//

import SwiftUI

/// The menu items of the views behind the page: the App Store preview with
/// Autopilot, then Sets, Template, Captions and Captures, the ones the app's
/// devices have. More (⋯) lists them, and Manage ▾ on the set's line, which
/// has no More (README-DS §30).
struct ScreenshotsViewItems: View {
    @Bindable var viewModel: ScreenshotsViewModel

    var body: some View {
        Button(String(localized: "App Store Preview & Autopilot", comment: "kind:menu · Screenshots' More menu")) { viewModel.tab = .preview }
            .accessibilityIdentifier("screenshots.page.views.preview")
        Divider()
        ForEach(viewModel.pageTabs) { tab in
            Button(tab.title) { viewModel.tab = tab }
                .accessibilityIdentifier("screenshots.page.views.\(tab.rawValue)")
        }
    }
}
