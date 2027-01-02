//
//  ScreenshotHandManageMenu.swift
//  Atlas
//

import SwiftUI

/// Manage ▾ beside the device menu: Add Screenshots…, Import a Folder…,
/// Delete All iPhone 6.9″ Screenshots in German…, and the template the
/// set is made from (board 93A: the template line left the page for here).
/// On the set's line (README-DS §30), which has no More (⋯), it ends with the
/// views behind the page; on All Languages those are all it has.
struct ScreenshotHandManageMenu: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    /// The views behind the page too: Captures, Sets….
    var showsViews = false

    var body: some View {
        Menu {
            if !viewModel.pageShowsAll { setItems }
            if showsViews {
                if !viewModel.pageShowsAll { Divider() }
                ScreenshotsViewItems(viewModel: viewModel)
            }
        } label: {
            Text("Manage")
        }
        .menuStyle(.button)
        .fixedSize()
        .accessibilityIdentifier("screenshots.hand.manage")
    }

    @ViewBuilder
    private var setItems: some View {
        let display = viewModel.displayType
        let count = viewModel.ownCount(locale: locale.code, displayType: display)
        Button("Add Screenshots…", systemImage: "plus") { viewModel.handSheet = .add([]) }
            .disabled(count >= ScreenshotHandSet.capacity)
        Button("Import a Folder…", systemImage: "folder") { viewModel.handSheet = .importFolder }
        Divider()
        Button("Delete All \(display.title) Screenshots in \(locale.name)…", systemImage: "trash", role: .destructive) {
            viewModel.handSheet = .deleteAll
        }
        .disabled(count == 0 || locale.code == viewModel.context.primaryLocale.code)
        if let line = viewModel.templateLine, viewModel.viewState.device.spec.pieces.showsCaptions {
            Divider()
            Text(line)
        }
    }
}
