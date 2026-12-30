//
//  ReleaseConfirmation.swift
//  Atlas
//

import SwiftUI

/// The question before a release action that can't be taken back ("Take 1.4
/// back from App Review?"), wherever its button is: the Overview's version
/// card, the Store Page of a version with App Review, a product page, an
/// event or the Submit sheet.
struct ReleaseConfirmation: ViewModifier {
    @Bindable var viewModel: ReleaseViewModel
    /// The Submit sheet's own: the page behind it stays quiet meanwhile.
    var isInSheet = false

    func body(content: Content) -> some View {
        content.confirmationDialog(
            viewModel.confirming.map(viewModel.question(of:)) ?? "",
            isPresented: Binding { viewModel.confirming != nil && viewModel.isSheetOpen == isInSheet } set: { if !$0 { viewModel.confirming = nil } },
            titleVisibility: .visible,
            presenting: viewModel.confirming
        ) { action in
            Button(action.confirmTitle(version: viewModel.versionString)) {
                Task { await viewModel.perform(action) }
            }
            .accessibilityIdentifier("overview.version.confirm")
            Button("Not Now", role: .cancel) {}
        } message: { action in
            Text(viewModel.consequence(of: action))
        }
    }
}
