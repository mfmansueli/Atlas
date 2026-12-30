//
//  AppTagsPreview.swift
//  Atlas
//

import SwiftUI

/// The app as the App Store in the United States shows it, with the tags
/// that show: an example, since Apple chooses which ones appear, and
/// whether in search or on the product page.
struct AppTagsPreview: View {
    let app: StoreApp
    let content: AppTagsContent
    /// What shows once everything queued has gone.
    let tags: [AppTag]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text("On the App Store", comment: "kind:section-title · App Tags, the example beside the list")
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.label)
                    .accessibilityAddTraits(.isHeader)
                Text("United States", comment: "kind:label · App Tags, where the example is from")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            card
            Text("An example. Apple chooses which tags appear, and where.", comment: "kind:footnote · App Tags, under the example")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appTags.preview")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Metrics.appTagsPreviewGap) {
            HStack(spacing: Metrics.appTagsPreviewGap) {
                AppIconTile(name: app.name, icon: app.icon, size: Metrics.appTagsPreviewIcon)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(verbatim: content.storeName ?? app.name)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(Palette.label)
                    if let subtitle = content.subtitle, !subtitle.isEmpty {
                        Text(verbatim: subtitle)
                            .atlasTextStyle(.subheadline)
                            .foregroundStyle(Palette.label2)
                    }
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                // The App Store's own button, in English there.
                Text(verbatim: "Get")
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.accentText)
                    .padding(.horizontal, Spacing.medium)
                    .frame(height: Metrics.appTagsPreviewButton)
                    .background(Palette.fill1, in: Capsule())
                    .accessibilityHidden(true)
            }
            if !tags.isEmpty {
                FlowLayout(spacing: Metrics.appTagChipSpacing) {
                    ForEach(tags) { AppTagChip(name: $0.name) }
                }
            }
        }
        .padding(Metrics.appTagsPreviewPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.popover, style: .continuous))
        .cardOutline(cornerRadius: Radius.popover)
        .depth(.card)
        // The App Store there reads left to right.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("appTags.preview.card")
    }
}
