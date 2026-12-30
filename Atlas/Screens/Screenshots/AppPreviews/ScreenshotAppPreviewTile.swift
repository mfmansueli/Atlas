//
//  ScreenshotAppPreviewTile.swift
//  Atlas
//

import SwiftUI

/// One App Preview in the language page's set: one App Store Connect has, or
/// a file waiting in Review & Push (which one it replaces), with Replace…, Move and
/// Delete in its menu.
struct ScreenshotAppPreviewTile: View {
    let slot: AppPreviewSetPush.Slot
    /// The App Preview App Store Connect has here, when it's kept.
    var live: LiveAppPreview?
    /// Where the set App Store Connect has is.
    let place: ScreenshotsPlace
    let position: Int
    let count: Int
    let displayType: ScreenshotDisplayType
    let services: any ScreenshotsServices
    let onReplace: () -> Void
    let onMove: (Int) -> Void
    let onDelete: () -> Void

    /// The poster frame App Store Connect made; a file still to push has none.
    @State private var frame: ImageLoadPhase = .loading

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            poster
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text(title)
                        .atlasTextStyle(.footnote)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(state)
                        .atlasTextStyle(.footnote)
                        .foregroundStyle(stateColor)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                menu
            }
        }
        .frame(width: Self.width)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.appPreviews.tile.\(position + 1)")
        .task(id: live?.id) { await loadFrame() }
    }

    static let width: CGFloat = 124

    private var aspect: CGFloat {
        guard let size = AppPreviewSpec.spec(for: displayType, landscape: false)?.pixelSize, size.width > 0 else { return 2 }
        return CGFloat(size.height) / CGFloat(size.width)
    }

    private var poster: some View {
        ZStack {
            if let image = frame.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
                // A veil so the play mark reads on any frame.
                Color.black.opacity(0.18)
                Image(systemName: "play.fill")
                    .atlasTextStyle(.title2)
                    .foregroundStyle(.white)
            } else {
                ImageLoadingTile(isLoading: frame.isLoading, systemImage: "play.fill")
            }
        }
        .frame(width: Self.width, height: (Self.width * aspect).rounded())
        .clipShape(RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("App Preview \(position + 1) of \(count), \(state)", comment: "kind:a11y"))
    }

    private func loadFrame() async {
        guard let live else {
            frame = .unavailable
            return
        }
        frame = .loading
        let image = await services.livePreviewPoster(live, pixelWidth: Int(Self.width * 2))
        guard !Task.isCancelled else { return }
        frame = ImageLoadPhase(finished: image)
    }

    /// "1 · Lumen-de.mov".
    private var title: String {
        slot.fileName.isEmpty ? "\(position + 1)" : "\(position + 1) · \(slot.fileName)"
    }

    private var stateColor: Color {
        guard slot.file == nil else { return Palette.label }
        return live?.isRefused == true ? Palette.err : Palette.label2
    }

    private var state: String {
        if slot.file == nil { return live?.processingTitle ?? place.title }
        if let client = slot.proposedBy { return String(localized: "Suggested by \(client.inSentence) · not pushed", comment: "kind:status") }
        return slot.replacesID == nil
            ? String(localized: "Added · not pushed", comment: "kind:status")
            : String(localized: "Replaces the current one · not pushed", comment: "kind:status · Screenshots, an App Preview")
    }

    private var menu: some View {
        Menu {
            Button(String(localized: "Replace…", comment: "kind:menu"), systemImage: "arrow.triangle.2.circlepath", action: onReplace)
            Button(String(localized: "Move Left", comment: "kind:menu"), systemImage: "arrow.left") { onMove(-1) }
                .disabled(position == 0)
            Button(String(localized: "Move Right", comment: "kind:menu"), systemImage: "arrow.right") { onMove(1) }
                .disabled(position >= count - 1)
            Divider()
            Button(String(localized: "Delete", comment: "kind:menu"), systemImage: "trash", role: .destructive, action: onDelete)
        } label: {
            Image(systemName: "ellipsis.circle")
                .accessibilityLabel(Text("App Preview \(position + 1) options", comment: "kind:a11y"))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityIdentifier("screenshots.appPreviews.menu.\(position + 1)")
    }
}
