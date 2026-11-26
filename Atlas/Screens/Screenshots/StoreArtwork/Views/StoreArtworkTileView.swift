//
//  StoreArtworkTileView.swift
//  Atlas
//

import SwiftUI

/// The header or the search artwork of one language: the image (or what
/// Apple shows without one: a dashed box saying the page starts with the
/// icon and name, or screenshots 1–3), its name and size, its state pill
/// and its Add ▾ or Edit ▾ button. What's not pushed has the blue
/// outline; what's to be deleted is dimmed.
struct StoreArtworkTileView: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let slot: StoreArtworkSlot
    let localeName: String
    /// Board 78's tile, or Header and Search's large one (board 94).
    var size: StoreArtworkTileSize = .regular

    private var place: StoreArtworkPlace { slot.place }

    private var width: CGFloat { size.width(place) }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            frame
            caption
        }
        .frame(width: width, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.artwork.\(place.rawValue)")
    }

    @ViewBuilder
    private var frame: some View {
        let height = size.height
        Group {
            switch slot.content {
            case .noHeader:
                StoreArtworkEmptyHeader(message: size.emptyHeaderMessage(localeName: localeName))
            case .searchShots:
                StoreArtworkSearchShots(viewModel: viewModel, locale: slot.locale, width: size.fallbackShotWidth)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.fill2, in: shape)
            case .live, .file:
                StoreArtworkImage(
                    services: viewModel.services, app: viewModel.app, content: slot.content, width: width, height: height, liveLoop: slot.liveLoopFile
                )
                .clipShape(shape)
                .opacity(slot.state == .willBeDeleted ? 0.45 : 1)
                .overlay {
                    if slot.state == .willBeDeleted { StoreArtworkDeletedMark() }
                }
            }
        }
        .frame(width: width, height: height)
        .overlay {
            switch slot.content {
            case .noHeader, .searchShots: EmptyView()
            case .live, .file:
                shape.strokeBorder(slot.state.isNotPushed ? Palette.accent : Palette.separator2, lineWidth: slot.state.isNotPushed ? 2.5 : 0.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(slot.accessibilityLabel(localeName: localeName)))
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("screenshots.artwork.\(place.rawValue).image")
    }

    @ViewBuilder
    private var caption: some View {
        if size == .large {
            // The spec gets the tile's whole width under the name, state and
            // menu: beside them it was cut ("up to 3840 × 2…") on the 3:2 tile.
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: Spacing.xSmall) {
                    title
                        .frame(maxWidth: .infinity, alignment: .leading)
                    stateAndMenu
                }
                spec
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            HStack(spacing: Spacing.xSmall) {
                VStack(alignment: .leading, spacing: 1) {
                    title
                    spec
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                stateAndMenu
            }
        }
    }

    private var title: some View {
        Text(size.title(place))
            .atlasTextStyle(.callout)
            .fontWeight(.semibold)
            .lineLimit(1)
    }

    private var spec: some View {
        Text(size.spec(place))
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
    }

    @ViewBuilder
    private var stateAndMenu: some View {
        Pill(text: slot.state.title(for: place), style: slot.state.pillStyle)
            .fixedSize()
            .accessibilityIdentifier("screenshots.artwork.\(place.rawValue).state")
        StoreArtworkMenuButton(viewModel: viewModel, slot: slot, localeName: localeName)
    }
}
