//
//  AppTagsPageView.swift
//  Atlas
//

import SwiftUI

/// App Tags (board 108, README-DS §22): the short labels Apple puts on the
/// app in the United States. Apple writes them, so each one can only be
/// hidden or shown again; beside them, an example of the app with the ones
/// that show. Tags belong to no version: the page has no version bar.
struct AppTagsPageView: View {
    let viewModel: AppInformationViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            switch viewModel.tags {
            case .idle, .loading: AppTagsSkeleton()
            case let .failed(message): error(message)
            case let .loaded(content): loaded(content)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appInformation.appTags")
    }

    @ViewBuilder
    private func loaded(_ content: AppTagsContent) -> some View {
        if viewModel.tagsErrorLine != nil {
            error(String(localized: "Couldn’t refresh the tags.", comment: "kind:error · App Tags page, what was read stays"))
        }
        if content.tags.isEmpty {
            noTags
        } else {
            // The preview goes when the page is too narrow for both.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Spacing.large) {
                    AppTagsCard(viewModel: viewModel)
                        .frame(minWidth: Metrics.appTagsListMinWidth, idealWidth: Metrics.appTagsListMinWidth, maxWidth: .infinity)
                    AppTagsPreview(app: viewModel.app, content: content, tags: viewModel.tagsTable?.shown ?? [])
                        .frame(width: Metrics.appTagsPreviewWidth)
                }
                AppTagsCard(viewModel: viewModel)
            }
        }
    }

    private func error(_ message: String) -> some View {
        AccessibilityLoadErrorView(message: message, requestLine: viewModel.tagsErrorLine, identifier: "appInformation.appTags") {
            Task { await viewModel.loadTags() }
        }
    }

    private var noTags: some View {
        Card {
            EmptyStateView(
                String(localized: "No tags yet", comment: "kind:empty-title · App Tags"),
                systemImage: AppInformationPage.appTags.systemImage,
                text: String(
                    localized: "Apple makes them on its own from your English (U.S.) texts. There’s nothing to do here.",
                    comment: "kind:empty-text · App Tags"
                ),
                size: .inline
            )
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appTags.empty")
    }
}
