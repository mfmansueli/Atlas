//
//  ScreenshotDeviceSizesPopover.swift
//  Atlas
//

import SwiftUI

/// Sizes (board 94): the device's name, the file rules, its table of
/// accepted sizes and which smaller devices use them, and a last line on
/// why it's required or how its sets work. On Apple Watch the first row is
/// the size the app's other languages already use.
struct ScreenshotDeviceSizesPopover: View {
    let spec: DeviceSpec
    let rows: [DeviceSpec.SizeRow]
    let footer: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(spec.name)
                .atlasTextStyle(.headline)
            Text(String(localized: "PNG or JPEG, no transparency. 1 to 10 for each language.", comment: "kind:label · Sizes popover"))
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.xxSmall) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    GridRow {
                        Text(row.title)
                            .fontWeight(row.isMain ? .semibold : .regular)
                            .foregroundStyle(row.isMain ? Palette.label : Palette.label2)
                        Text(row.value)
                            .monospacedDigit()
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .atlasTextStyle(.subheadline)
            Text(footer)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Spacing.large)
        .frame(width: Metrics.screenshotSizesPopoverWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(String(localized: "\(spec.name) sizes", comment: "kind:a11y · Sizes popover")))
        .accessibilityIdentifier("screenshots.page.sizes")
    }
}
