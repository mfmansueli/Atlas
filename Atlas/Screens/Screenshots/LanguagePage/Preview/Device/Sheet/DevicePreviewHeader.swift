//
//  DevicePreviewHeader.swift
//  Atlas
//

import SwiftUI

/// The title of Preview's sheet for an app without an iPhone version, the
/// language and device under it, and Now · After the Push with how many
/// things change, when something waits in Review & Push.
struct DevicePreviewHeader: View {
    let subtitle: String
    let changeCount: Int
    @Binding var side: DevicePreviewSide

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text("On the App Store", comment: "kind:title")
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("screenshots.preview.title")
                Text(verbatim: subtitle)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("screenshots.preview.subtitle")
            }
            if changeCount > 0 {
                BadgedSegments(
                    label: String(localized: "Version", comment: "kind:field-label"),
                    options: [
                        (value: DevicePreviewSide.now, title: String(localized: "Now", comment: "kind:label"), count: 0),
                        (
                            value: .after,
                            title: String(localized: "After the Push", comment: "kind:segment · Preview, the page with what waits in Review & Push"),
                            count: changeCount
                        ),
                    ],
                    selection: $side, identifier: "screenshots.preview.side", tone: .changes
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }
}
