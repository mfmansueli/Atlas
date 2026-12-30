//
//  StorePageAskHost.swift
//  Atlas
//

import SwiftUI

/// The host of the toolbar's Suggest Texts… (board 57): the button is the
/// toolbar's, and the request runs from the page, whichever of its views
/// shows.
struct StorePageAskHost: View {
    @Bindable var viewModel: StorePageViewModel

    var body: some View {
        if viewModel.isLoaded, viewModel.tracksSuggestions, viewModel.mode != .inAppTexts {
            SuggestionAskButton(
                appID: viewModel.app.id,
                area: .storePage,
                requestsAsk: $viewModel.requestsAsk,
                prompt: viewModel.suggestionPrompt,
                generator: viewModel,
                appName: viewModel.app.name,
                onRequestFinished: { viewModel.toast = ToastMessage(text: $0) },
                showsButton: false
            )
        }
    }
}
