//
//  ScreenshotsTopBar.swift
//  Atlas
//

import SwiftUI

/// The top of Screenshots, as App Information's (board 88 / 93A): the
/// section's sentence and, under it in blue, "10 suggestions · about 5
/// min"; on the right Accept n in <language> (secondary, one language open
/// with suggestions) and Accept All Languages with its count (primary).
/// While Accept All Languages doesn't ask first, the line under it says so.
/// While Apple has the version, only the sentence.
struct ScreenshotsTopBar: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @Environment(AppPreferences.self) private var preferences
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        let model = model
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            SectionHeader(subtitle: viewModel.versionSentence) {
                if !viewModel.canEditCaptions {
                    // Apple has the version: its bar says what waits.
                    EmptyView()
                } else if let estimate = model.estimateText {
                    Text(estimate)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.accentText)
                        .lineLimit(1)
                        .accessibilityLabel(Text(model.estimateAccessibilityText))
                        .accessibilityIdentifier("screenshots.top.estimate")
                } else {
                    SectionSummaryLine()
                }
            } trailing: {
                if viewModel.offersPageTest { pageTestButton }
                if model.showsAcceptHere {
                    Button(model.acceptHereTitle) {
                        Task { await viewModel.acceptCaptionsHere() }
                    }
                    .secondaryButton()
                    .accessibilityIdentifier("screenshots.top.acceptHere")
                }
                if viewModel.canEditCaptions { acceptAll(model) }
            }
            if viewModel.canEditCaptions, model.showsAcceptsRightAway {
                ScreenshotsAcceptsRightAwayLine(viewModel: viewModel)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.top")
    }

    /// Another icon, other screenshots or App Previews, shown to some
    /// people; a suggestion waiting for it shows its count.
    private var pageTestButton: some View {
        Button { viewModel.openPageTest() } label: {
            HStack(spacing: Spacing.xSmall) {
                Text("Page Test", comment: "kind:button · Screenshots, opens the page test")
                SuggestionBadge(count: viewModel.pageTestSuggestionCount, isSmall: true)
            }
        }
        .secondaryButton()
        .help(Text("Try another icon, screenshots or App Previews with some people", comment: "kind:tooltip · Screenshots, Page Test"))
        .accessibilityValue(viewModel.pageTestSuggestionCount == 0 ? Text(verbatim: "") : Text("1 suggestion", comment: "kind:accessibility-label"))
        .accessibilityIdentifier("screenshots.top.pageTest")
    }

    private var model: ScreenshotsTopModel {
        ScreenshotsTopModel(
            bar: viewModel.languageBarModel(acceptsRightAway: preferences.acceptsAllWithoutAsking),
            showsAllLanguages: viewModel.pageShowsAll
        )
    }

    /// Prominent while there's something to accept; once every language is
    /// reviewed a plain ✓ that says so, not a blue button that does nothing.
    @ViewBuilder
    private func acceptAll(_ model: ScreenshotsTopModel) -> some View {
        if model.acceptAllIsPrimary {
            acceptAllButton(model).primaryButton()
        } else {
            acceptAllButton(model).secondaryButton()
        }
    }

    private func acceptAllButton(_ model: ScreenshotsTopModel) -> some View {
        Button {
            let accept = {
                _ = Task { await viewModel.acceptAllCaptions(withoutAsking: preferences.acceptsAllWithoutAsking) }
            }
            // One language's captions are free with Accept n in it too.
            if model.acceptAllNeedsPro {
                pro.require(model.paywall, then: accept)
            } else {
                accept()
            }
        } label: {
            HStack(spacing: Spacing.xSmall) {
                Image(systemName: model.acceptAllIsPrimary ? "sparkles" : "checkmark")
                    .imageScale(.small)
                Text(model.acceptAllTitle)
                if pro.showsMarks, model.acceptAllNeedsPro { ProChip(isOnAccent: model.acceptAllIsPrimary) }
                SuggestionBadge(count: model.totalCount)
            }
        }
        .disabled(model.totalCount == 0)
        .help(model.acceptAllAccessibilityText)
        .accessibilityLabel(Text(model.acceptAllAccessibilityText))
        .accessibilityIdentifier("screenshots.top.acceptAll")
    }
}
