//
//  StoreArtworkCopySheet.swift
//  Atlas
//

import SwiftUI

/// "Use the English (U.S.) Artwork in Other Languages" (board 94): which
/// of the source's header and search results artwork to copy (only those
/// it has), the languages that get them with what each shows now, how
/// many are selected, Cancel and Copy to N Languages. Each language gets
/// its own copy, waiting in Review & Push.
struct StoreArtworkCopySheet: View {
    @Bindable var viewModel: ScreenshotsViewModel
    @State private var draft: StoreArtworkCopyDraft

    init(viewModel: ScreenshotsViewModel, draft: StoreArtworkCopyDraft) {
        self.viewModel = viewModel
        _draft = State(initialValue: draft)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(draft.title)
                    .atlasTextStyle(.title2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("screenshots.artworkCopy.title")
                Text(draft.message)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            VStack(alignment: .leading, spacing: Spacing.medium) {
                places
                languages
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            Divider()
            footer
        }
        .frame(width: Metrics.artworkCopySheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.artworkCopy")
    }

    /// Header and Search results artwork, those the source has.
    private var places: some View {
        HStack(spacing: Spacing.large) {
            ForEach(draft.available, id: \.self) { place in
                Toggle(isOn: Binding { draft.isChecked(place) } set: { _ in draft.toggle(place) }) {
                    Text(place.title)
                        .atlasTextStyle(.body)
                }
                .toggleStyle(.checkbox)
                .accessibilityIdentifier("screenshots.artworkCopy.place.\(place.rawValue)")
            }
        }
    }

    private var languages: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(draft.languages) { language in
                    Toggle(isOn: Binding { language.isChecked } set: { _ in draft.toggle(language: language.id) }) {
                        HStack(spacing: Spacing.small) {
                            FlagTile(regionCode: language.locale.regionCode)
                            Text(language.locale.name)
                                .atlasTextStyle(.body)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(language.nowTitle)
                                .atlasTextStyle(.subheadline)
                                .foregroundStyle(Palette.label2)
                                .lineLimit(1)
                        }
                    }
                    .toggleStyle(.checkbox)
                    .padding(.horizontal, Spacing.small)
                    .padding(.vertical, Spacing.xSmall)
                    .accessibilityLabel(Text(language.accessibilityLabel))
                    .accessibilityIdentifier("screenshots.artworkCopy.language.\(language.id)")
                }
            }
            .padding(Spacing.xxSmall)
        }
        .frame(maxHeight: Metrics.artworkCopyListMaxHeight)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.banner, style: .continuous).strokeBorder(Palette.separator2)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.artworkCopy.languages")
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Text(draft.summary)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("screenshots.artworkCopy.summary")
            Button(String(localized: "Cancel", comment: "kind:button")) { viewModel.artworkCopy = nil }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("screenshots.artworkCopy.cancel")
            Button(draft.copyTitle) {
                let draft = draft
                Task { await viewModel.copyStoreArtwork(draft) }
            }
            .primaryButton(isDefault: true)
            .disabled(!draft.canCopy)
            .accessibilityIdentifier("screenshots.artworkCopy.copy")
        }
        .padding(Spacing.large)
    }
}
