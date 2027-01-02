//
//  ScreenshotHandAddTile.swift
//  Atlas
//

import SwiftUI

/// The empty slot at the end of the set (board 93A): "5 more allowed",
/// "Drop PNG or JPEG files here" and Add Files…, while there's room. Files
/// dropped on it are added. It's the size of the screenshots before it: a
/// narrow column beside an iPhone's, as wide as a Mac's.
struct ScreenshotHandAddTile: View {
    let room: Int
    let height: CGFloat
    var width = Metrics.screenshotAddTileWidth
    var cornerRadius = Radius.card
    /// A small window's Mac and Apple Vision Pro slot, 105 pt tall.
    var isTight = false
    let onAdd: () -> Void
    let onDrop: ([ScreenshotHandChosenFile]) -> Void

    @State private var isTargeted = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        VStack(spacing: Spacing.xSmall) {
            Text(roomTitle)
                .atlasTextStyle(.callout)
                .fontWeight(.semibold)
                .monospacedDigit()
            Text(String(localized: "Drop PNG or JPEG files here", comment: "kind:label · the empty slot of a set"))
                .atlasTextStyle(width > Metrics.screenshotAddTileWidth ? .callout : .subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            Button(String(localized: "Add Files…", comment: "kind:button · opens Add Screenshots"), action: onAdd)
                .buttonStyle(.bordered)
                // At the regular size the tile cut it: "Add File…".
                .controlSize(.small)
                .accessibilityLabel(Text(String(localized: "Add Files, \(roomTitle)", comment: "kind:a11y · the empty slot's button")))
                .accessibilityIdentifier("screenshots.hand.addTile.add")
        }
        .multilineTextAlignment(.center)
        .padding(isTight ? Spacing.xxSmall : Spacing.small)
        .frame(width: width)
        .frame(minHeight: height)
        .background(isTargeted ? Palette.accentTint : Palette.fill1, in: shape)
        .overlay {
            shape.strokeBorder(
                isTargeted ? Palette.accent : Palette.label3,
                style: StrokeStyle(lineWidth: Metrics.dropZoneLineWidth, dash: Metrics.dropZoneDash)
            )
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = ScreenshotHandDrop.files(from: urls)
            guard !files.isEmpty else { return false }
            onDrop(files)
            return true
        } isTargeted: { isTargeted = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(String(localized: "Empty slot, \(roomTitle)", comment: "kind:a11y · the empty slot of a set")))
        .accessibilityIdentifier("screenshots.hand.addTile")
    }

    /// "5 more allowed".
    private var roomTitle: String {
        room == 1
            ? String(localized: "1 more allowed", comment: "kind:label · room left in a set")
            : String(localized: "\(room) more allowed", comment: "kind:label · room left in a set")
    }
}
