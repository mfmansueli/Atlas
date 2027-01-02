//
//  ScreenshotsShotsTab.swift
//  Atlas
//

import SwiftUI

/// The Screenshots tab on one language (board 93A/94): the device's
/// screenshots (App Preview first, thumbnails in each device's
/// proportions, the empty slot "5 more allowed"), the missing-screenshots
/// banner, the language's App Previews and what waits to be reviewed.
/// Suggested captions show only on the devices with captions
/// (`DeviceSpec.pieces`).
struct ScreenshotsShotsTab: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    /// The page is under 760 pt.
    var isCompact = false

    private var device: DeviceSpec.Device { viewModel.viewState.device }

    var body: some View {
        if device.spec.sameSizeInEveryLanguage, let change = viewModel.watchSizeChange {
            WatchNewSizeNote(viewModel: viewModel, change: change)
        }
        ScreenshotHandSetView(viewModel: viewModel, locale: locale, isCompact: isCompact)
        // While Apple has the version, the set above shows what was sent and
        // nothing here can be changed or accepted.
        if viewModel.canEditShots {
            if viewModel.takesAppPreviews(device.displayType) {
                ScreenshotAppPreviewsSection(viewModel: viewModel, locale: locale)
            }
            suggestions
        }
    }

    @ViewBuilder
    private var suggestions: some View {
        let display = device.displayType
        let captions = device.spec.pieces.showsCaptions ? viewModel.proposedCaptions(in: locale) : []
        let files = viewModel.handProposals(locale: locale.code, displayType: display)
        let arrangements = viewModel.handArrangements(locale: locale.code, displayType: display)
        ForEach(arrangements) { arrangement in
            ScreenshotHandArrangementCard(viewModel: viewModel, arrangement: arrangement)
        }
        ForEach(files) { proposal in
            ScreenshotHandProposalCard(viewModel: viewModel, proposal: proposal)
        }
        if captions.isEmpty, !files.isEmpty || !arrangements.isEmpty {
            EmptyView()
        } else if captions.isEmpty {
            Text(String(localized: "Nothing to review in \(locale.name).", comment: "kind:empty · the language page"))
                .atlasTextStyle(.callout)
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
