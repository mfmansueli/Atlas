//
//  PromotedStorePreviewView.swift
//  Atlas
//

import SwiftUI

/// "On the App Store": how search and the app's page show the app and its
/// promoted purchases. Only what people can see, or what's coming, and
/// the line under it says which.
struct PromotedStorePreviewView: View {
    let preview: PromotedStorePreview
    let app: StoreApp

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 0) {
                Text("On the App Store", comment: "kind:section-title · the App Store preview of promoted purchases")
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("In search and on \(app.name)’s page", comment: "kind:description · the App Store preview of promoted purchases")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            VStack(alignment: .leading, spacing: Spacing.medium) {
                PromotedStoreRow(
                    title: app.name, detail: nil, button: String(localized: "Get", comment: "kind:label · the App Store's button, in a preview")
                ) {
                    AppIconTile(name: app.name, icon: app.icon, size: Metrics.promotedPictureSize)
                }
                ForEach(preview.entries) { entry in
                    PromotedStoreRow(title: entry.name, detail: entry.detail, button: entry.price) {
                        PromotedPictureView(source: entry.picture, app: preview.moment == .example ? app : nil)
                    }
                    .accessibilityIdentifier("pricing.promoted.preview.\(entry.owner.id)")
                }
            }
            .padding(Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.raised, in: shape)
            .overlay {
                shape.strokeBorder(contrast == .increased ? Palette.separator2 : Palette.separator, lineWidth: contrast == .increased ? 1 : 0.5)
            }
            .depth(.card)
            Text(preview.caption(appName: app.name))
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("pricing.promoted.preview.caption")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.promoted.preview")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.popover, style: .continuous)
    }
}
