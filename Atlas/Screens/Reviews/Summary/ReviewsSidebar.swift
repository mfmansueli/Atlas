//
//  ReviewsSidebar.swift
//  Atlas
//

import SwiftUI

/// Beside the list: the Ratings card, Apple's own summary of the reviews
/// when it has one, then "What people write about": the groups with their
/// actions in Pro, what Pro adds in Free.
struct ReviewsSidebar: View {
    @Bindable var viewModel: ReviewsViewModel
    let onThemeAction: (ReviewThemeSummary) -> Void
    let onUpgrade: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                RatingsCard(summary: viewModel.ratingsSummary)
                appleSummaries
                HStack(spacing: Spacing.small) {
                    Text("What people write about")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    if viewModel.isPro, let source = viewModel.suggestionSource {
                        SuggestionSourceTag(source: .assistant(client: source), isShort: true)
                    }
                }
                .padding(.top, Spacing.xxSmall)
                themes
            }
            .padding(.bottom, Spacing.large)
        }
        .leavesChatRoom()
        .scrollIndicators(.never)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("reviews.sidebar")
    }

    /// Nothing at all while Apple has none for the country.
    @ViewBuilder
    private var appleSummaries: some View {
        let choice = viewModel.appleSummary
        ForEach(choice.shown) { summary in
            AppleReviewSummaryCard(
                summary: summary, text: viewModel.displayText(for: summary), namesPlatform: choice.namesPlatform,
                othersText: summary.id == choice.shown.last?.id ? choice.othersText : nil
            ) { viewModel.toggleTranslation(summary) }
        }
    }

    @ViewBuilder
    private var themes: some View {
        let summaries = viewModel.themeSummaries
        if !viewModel.isPro {
            Card(padding: Spacing.medium) {
                Text("Pro groups every review, in every language: what’s broken, wanted or loved. Each group ends with a next step.")
                    .font(.callout)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Upgrade to Pro…", action: onUpgrade)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    .buttonBorderShape(.capsule)
                    .accessibilityIdentifier("reviews.themes.upgrade")
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("reviews.themes.locked")
        } else if summaries.isEmpty {
            Card(padding: Spacing.medium) {
                Text(viewModel.appleThemesLine ?? String(localized: "No groups yet. Your assistant groups reviews by subject, each with a next step."))
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if viewModel.appleThemesLine == nil {
                    ReviewsAskButton(app: viewModel.app)
                        .controlSize(.regular)
                        .buttonBorderShape(.capsule)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("reviews.themes.empty")
        } else {
            ForEach(summaries) { summary in
                ReviewThemeCard(summary: summary) { onThemeAction(summary) }
            }
        }
    }
}
