//
//  MainWindowState.swift
//  Atlas
//

import Foundation

/// What a main window shows, kept while another one covers it: the Sample
/// App takes over the window, and going back finds the same app, the same
/// page and its models (README-DS §29). `MainView` fills it the first time
/// it's made and reads it from then on.
@MainActor
final class MainWindowState {
    struct Content {
        let viewModel: AppListViewModel
        let summaries: AppSummaryStore
        let navigator: WorkspaceNavigator
        let sectionModels: WorkspaceSectionModels
    }

    private(set) var content: Content?

    /// The content kept, or `make`'s from now on.
    func content(or make: () -> Content) -> Content {
        if let content { return content }
        let made = make()
        content = made
        return made
    }

    /// The app that shows, for “Back to Habitat”.
    var appName: String? { content?.viewModel.selectedApp?.name }
}
