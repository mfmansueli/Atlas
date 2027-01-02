//
//  WatchSizeRow.swift
//  Atlas
//

import SwiftUI

/// One Apple Watch size in the size sheet: a radio button, the size, "In
/// use" on the app's and the watches it's for. The whole row is the button.
struct WatchSizeRow: View {
    let size: PixelSize
    let isInUse: Bool
    let isSelected: Bool
    /// Its place in the list, from 1, and how many there are.
    let position: (Int, of: Int)
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? Palette.accent : Palette.label2)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    HStack(spacing: Spacing.small) {
                        Text(DeviceSpec.pixelsTitle(size))
                            .atlasTextStyle(.headline)
                            .monospacedDigit()
                        if isInUse { Pill(text: String(localized: "In use"), style: .neutral) }
                    }
                    if let watches {
                        Text(watches)
                            .atlasTextStyle(.subheadline)
                            .foregroundStyle(Palette.label2)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, Spacing.small)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spoken))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("screenshots.watchSize.\(size.width)x\(size.height)")
    }

    private var watches: String? { DeviceSpec.watchModels(for: size) }

    /// "422 by 514 pixels, Ultra 3 and Ultra 4, 1 of 6", or "396 by 484
    /// pixels, in use".
    private var spoken: String {
        let pixels = WatchSizeText.spoken(size)
        if isInUse { return String(localized: "\(pixels), in use", comment: "kind:accessibility-label · the Apple Watch size the app uses") }
        return String(
            localized: "\(pixels), \(watches ?? ""), \(position.0) of \(position.of)",
            comment: "kind:accessibility-label · an Apple Watch size, its watches and its place in the list"
        )
    }
}
