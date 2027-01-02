//
//  CampaignLinkRowView.swift
//  Atlas
//

import SwiftUI

/// One link: its name (with the page views it brought), the page it opens,
/// its first downloads and Copy. Right-click takes it off the list.
struct CampaignLinkRowView: View {
    let row: CampaignLinkRow
    let onCopy: () -> Void
    let onRemove: () -> Void

    var body: some View {
        CampaignLinkColumns {
            name
            Text(row.opens)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            downloads
            copy
        }
        .padding(.vertical, Spacing.small)
        .contentShape(Rectangle())
        .contextMenu {
            Button(String(localized: "Copy Link", comment: "kind:menu-item · Analytics, Links"), systemImage: "doc.on.doc", action: onCopy)
                .disabled(row.url == nil)
            Divider()
            Button(role: .destructive, action: onRemove) {
                Label(String(localized: "Remove from List", comment: "kind:menu-item · Analytics, Links"), systemImage: "trash")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("analytics.links.row.\(row.id)")
    }

    private var name: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(row.name)
                .atlasTextStyle(.headline)
                .fixedSize(horizontal: false, vertical: true)
            if let caption = row.caption {
                Text(caption)
                    .atlasTextStyle(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .help(Text(verbatim: row.origin))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: row.spoken))
        .accessibilityHint(Text(verbatim: row.origin))
        .accessibilityAction(named: Text("Remove from List", comment: "kind:menu-item · Analytics, Links"), onRemove)
        .accessibilityIdentifier("analytics.links.name")
    }

    private var downloads: some View {
        VStack(alignment: .trailing, spacing: Spacing.tiny) {
            Text(row.numbers.text)
                .atlasTextStyle(.headline)
                .monospacedDigit()
                .foregroundStyle(row.numbers.downloads == nil ? Palette.label2 : Palette.label)
            if let reason = row.numbers.reason {
                Text(reason)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .help(Text(verbatim: row.numbers.detail))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var copy: some View {
        if row.url != nil {
            Button(String(localized: "Copy", comment: "kind:button · Analytics, Links"), action: onCopy)
                .controlSize(.regular)
                .accessibilityLabel(Text("Copy the link for \(row.name)", comment: "kind:accessibility-label · Analytics, Links"))
                .accessibilityIdentifier("analytics.links.copy")
                .frame(maxWidth: .infinity, alignment: .trailing)
        } else {
            Color.clear
                .frame(height: 0)
                .accessibilityHidden(true)
        }
    }
}
