//
//  DevicePageEmptySlot.swift
//  Atlas
//

import SwiftUI

/// The slot where a page's screenshots go, while the app has none. It adds
/// them when they can change.
struct DevicePageEmptySlot: View {
    let size: CGSize?
    let height: CGFloat
    let radius: CGFloat
    var onAdd: (() -> Void)?

    var body: some View {
        if let onAdd {
            Button(action: onAdd) { slot }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("No screenshots yet. Add Screenshots", comment: "kind:accessibility-label · Preview, the page's empty slot"))
                .accessibilityIdentifier("screenshots.preview.empty")
        } else {
            slot
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("screenshots.preview.empty")
        }
    }

    private var slot: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return Text("No screenshots yet", comment: "kind:empty-state")
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .multilineTextAlignment(.center)
            .padding(Spacing.small)
            .frame(maxWidth: size?.width ?? .infinity)
            .frame(height: height)
            .overlay { shape.strokeBorder(Palette.label3, style: Metrics.devicePreviewSlotStroke) }
            .contentShape(shape)
    }
}
