//
//  ScreenshotsShotsTab.swift
//  Atlas
//

import SwiftUI

/// The Screenshots tab on one language (board 93A/94): the device's
/// screenshots (App Preview first on iPhone, thumbnails in each device's
/// proportions, the empty slot "5 more allowed"), the missing-screenshots
/// banner, the language's App Previews and its suggested captions.
///
/// Agent 2 owns this file. Phase 0: the old page's content, moved here.
struct ScreenshotsShotsTab: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        ScreenshotHandSetView(viewModel: viewModel, locale: locale, width: thumbnailWidth)
        if viewModel.takesAppPreviews(viewModel.displayType) {
            ScreenshotAppPreviewsSection(viewModel: viewModel, locale: locale)
        }
        suggestions
    }

    /// iPhone 142 pt wide; the wider devices' screenshots a bit wider.
    private var thumbnailWidth: CGFloat {
        switch viewModel.displayType {
        case .iPhone, .iPhoneDuo: 142
        case .watch: 110
        default: 210
        }
    }

    @ViewBuilder
    private var suggestions: some View {
        let captions = viewModel.proposedCaptions(in: locale)
        let files = viewModel.handProposals(locale: locale.code, displayType: viewModel.displayType)
        let arrangements = viewModel.handArrangements(locale: locale.code, displayType: viewModel.displayType)
        ForEach(arrangements) { arrangement in
            ScreenshotHandArrangementCard(viewModel: viewModel, arrangement: arrangement)
        }
        ForEach(files) { proposal in
            ScreenshotHandProposalCard(viewModel: viewModel, proposal: proposal)
        }
        if captions.isEmpty, !files.isEmpty || !arrangements.isEmpty {
            EmptyView()
        } else if captions.isEmpty {
            Text("Nothing to review in \(locale.name).")
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("screenshots.page.nothing")
        } else {
            VStack(alignment: .leading, spacing: Spacing.small) {
                ForEach(captions) { caption in
                    ProposedCaptionCard(
                        caption: caption,
                        current: viewModel.currentHeadline(locale: caption.locale, slot: caption.slot),
                        isRightToLeft: locale.isRTL,
                        onUseNaturalVersion: { Task { await viewModel.useNaturalCaption(caption) } },
                        onUndoNaturalVersion: { Task { await viewModel.undoNaturalCaption(caption) } },
                        onDismiss: { Task { await viewModel.dismissCaption(caption) } },
                        onUseAndEdit: { Task { await viewModel.useAndEditCaption(caption) } },
                        // Immediate, so the caption leaves in the accept's spring.
                        onAccept: { Task.immediate { await viewModel.acceptCaption(caption) } }
                    )
                }
            }
        }
    }
}
