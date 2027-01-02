//
//  LanguagePageThumbnail.swift
//  Atlas
//

import SwiftUI

/// One screenshot on the language page, large: its render, file or live
/// image (or, with Suggested, drawn with the suggested caption and a purple
/// ring), its number, and its state under it ("Caption suggested",
/// "Replaced · not pushed", "Will be deleted", "Sent"). Clicking selects it
/// for the bar above the set; a double click or Show Larger opens the
/// full-size viewer; dropping a file on it asks to replace it. While Apple
/// has the version it says "Sent" and clicking shows it larger. On Mac,
/// Apple Vision Pro and Apple Watch (README-DS §30) the state is under its
/// left edge and one that isn't pushed has a blue edge.
struct LanguagePageThumbnail: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let item: ScreenshotHandPageItem
    let localeName: String
    let device: DeviceSpec.Device
    let width: CGFloat
    let height: CGFloat
    /// The number on it, its place among the device's screenshots.
    let number: Int

    @State private var isTargeted = false

    private var cell: ScreenshotCell { item.cell }
    private var style: ScreenshotDeviceThumbnail.Style { ScreenshotDeviceThumbnail.style(for: device) }
    /// Suggested captions on it: only on devices with captions.
    private var showsSuggestions: Bool { device.spec.pieces.showsCaptions }

    var body: some View {
        let status = shownStatus
        let preview = suggestedPreview
        VStack(alignment: style == .phone ? .center : .leading, spacing: style == .phone ? Spacing.xSmall : Metrics.screenshotStateGap) {
            Button(action: open) {
                image(preview)
            }
            .buttonStyle(.plain)
            .simultaneousGesture(TapGesture(count: 2).onEnded { openViewer() })
            .contextMenu { menu }
            .dropDestination(for: URL.self) { urls, _ in
                guard viewModel.canEditShots, !item.isDeleted, let file = ScreenshotHandDrop.files(from: urls).first else { return false }
                viewModel.handSelection = ScreenshotHandSelection(locale: cell.key.locale, displayType: cell.key.displayType, slotID: item.id)
                viewModel.handSheet = .replace(slotID: item.id, file: file)
                return true
            } isTargeted: { isTargeted = viewModel.canEditShots && $0 }
            Pill(text: status.title, style: pillStyle(status.isSuggested))
                .fixedSize()
            if isInSearch { StoreArtworkInSearchMark() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityText(status.isSuggested)))
        .accessibilityAddTraits(item.isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { open() }
        .accessibilityAction(named: Text("Show Larger")) { openViewer() }
        .accessibilityIdentifier("screenshots.page.shot.\(item.position)")
    }

    @ViewBuilder
    private var menu: some View {
        Button("Show Larger", systemImage: "arrow.up.left.and.arrow.down.right") { openViewer() }
            .disabled(cell.image == CellImageSource.none)
        if !item.isDeleted, viewModel.canEditShots {
            Divider()
            Button("Replace…", systemImage: "arrow.triangle.2.circlepath") {
                select()
                viewModel.handSheet = .replace(slotID: item.id, file: nil)
            }
            Button("Delete…", systemImage: "trash", role: .destructive) {
                select()
                viewModel.handSheet = .delete(slotID: item.id)
            }
            .disabled(!viewModel.canDeleteHand(item))
        }
        if cell.hand?.isChanged == true, viewModel.canEditShots {
            Button("Undo Change", systemImage: "arrow.uturn.backward") {
                select()
                Task { await viewModel.undoSelectedHand() }
            }
        }
    }

    /// Selects it for the bar above the set; with nothing to change there,
    /// shows it larger.
    private func open() {
        if viewModel.canEditShots { viewModel.selectHand(item) } else { openViewer() }
    }

    private func select() {
        viewModel.handSelection = ScreenshotHandSelection(locale: cell.key.locale, displayType: cell.key.displayType, slotID: item.id)
    }

    /// The viewer shows the template's slots; a file or a deleted place has
    /// no slot there, so it opens at the nearest one.
    private func openViewer() {
        guard cell.image != CellImageSource.none else { return }
        let slot = min(cell.key.slot, max(0, viewModel.matrix.slotCount(on: cell.key.displayType) - 1))
        viewModel.openViewer(ScreenshotCellKey(locale: cell.key.locale, displayType: cell.key.displayType, slot: slot))
    }

    private func pillStyle(_ isSuggested: Bool) -> PillStyle {
        if isSuggested { return .machineTranslated }
        if item.isDeleted { return .danger }
        return cell.state.isPending ? .accent : .outline
    }

    /// "Caption suggested" only where suggestions show.
    private var shownStatus: (title: String, isSuggested: Bool) {
        let status = viewModel.pageStatus(of: cell)
        guard status.isSuggested, !showsSuggestions else { return status }
        return (cell.state.isPending ? cell.state.title : viewModel.unchangedTitle, false)
    }

    /// With Suggested picked and a caption suggested: the slot drawn with it.
    private var suggestedPreview: SlotPreview? {
        guard showsSuggestions, viewModel.showsSuggestedCaptions, cell.image.renderJob != nil, cell.hand?.isChanged != true,
              let caption = viewModel.proposedCaption(for: cell) else { return nil }
        return viewModel.proposedPreview(for: caption, on: cell.key.displayType)
    }

    @ViewBuilder
    private func image(_ preview: SlotPreview?) -> some View {
        let radius = ScreenshotDeviceThumbnail.cornerRadius(for: device)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Group {
            if let preview {
                SlotPreviewImage(preview: preview, capture: viewModel.captureImage(for: preview), width: width)
            } else if let image = viewModel.thumbnail(for: cell) {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: width, height: height)
            } else {
                ImageLoadingTile(isLoading: viewModel.isRendering(cell) || cell.image.handFile != nil, systemImage: nil)
                    .frame(width: width, height: height)
            }
        }
        .frame(width: width, height: height)
        .background(style == .watch ? Color.black : Color.clear)
        .clipShape(shape)
        .opacity(item.isDeleted ? 0.45 : 1)
        .overlay(alignment: style == .watch ? .bottom : .topLeading) {
            ScreenshotNumberBadge(number: number)
                .padding(style == .watch ? .bottom : [.top, .leading], numberInset)
        }
        .overlay {
            if item.isDeleted {
                Text("Will be deleted")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, Spacing.xSmall)
                    .padding(.vertical, 2)
                    .background(Palette.errMark, in: Capsule())
                    .accessibilityHidden(true)
            }
        }
        .overlay {
            shape.strokeBorder(ringColor(preview), lineWidth: ringWidth(preview))
        }
        .background {
            // Not pushed is blue too there, so the one picked has a halo.
            if item.isSelected, style != .phone {
                RoundedRectangle(cornerRadius: radius + Spacing.xxSmall, style: .continuous)
                    .fill(Palette.accentTint)
                    .padding(-Spacing.xxSmall)
            }
        }
        .contentShape(shape)
    }

    private var numberInset: CGFloat {
        switch style {
        case .phone: Spacing.xxSmall
        case .window: Metrics.screenshotNumberInset
        case .watch: Metrics.screenshotNumberBottomInset
        }
    }

    private func ringColor(_ preview: SlotPreview?) -> Color {
        if item.isSelected || isTargeted { return Palette.accent }
        if preview != nil { return Palette.aiFill }
        return showsPendingRing ? Palette.accent : Palette.separator2
    }

    private func ringWidth(_ preview: SlotPreview?) -> CGFloat {
        if item.isSelected || isTargeted { return 3 }
        return preview != nil || showsPendingRing ? Metrics.screenshotStateRing : 0.5
    }

    /// "Not pushed" has a blue edge where the screenshots lie down and on
    /// Apple Watch.
    private var showsPendingRing: Bool {
        style != .phone && cell.state.isPending && !item.isDeleted
    }

    /// Screenshots 1–3 on iPhone: what search results show (board 78).
    private var isInSearch: Bool {
        !item.isDeleted && StoreArtworkRules.marksInSearch(keptIndex: item.position, display: cell.key.displayType)
    }

    /// "Screenshot 2, German, Replaced · not pushed, in search, selected"; on
    /// the page of the set's line, without the language: "Screenshot 2,
    /// caption suggested".
    private func accessibilityText(_ isSuggested: Bool) -> String {
        var parts = [String(localized: "Screenshot \(number)")]
        if viewModel.hasHeaderAndSearch { parts.append(localeName) }
        parts.append(isSuggested ? String(localized: "caption suggested") : viewModel.stateTitle(of: cell))
        if isInSearch { parts.append(String(localized: "in search", comment: "kind:label")) }
        if item.isSelected { parts.append(String(localized: "selected")) }
        return parts.joined(separator: ", ")
    }
}
