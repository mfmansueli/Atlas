//
//  LostChangesNote.swift
//  Atlas
//

import SwiftUI

/// LostChanges (README-DS §33): changes made by hand and not pushed that
/// restoring drops, and See Them….
struct LostChangesNote: View {
    let title: String
    let detail: String
    let onSee: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .atlasTextStyle(.headline)
                Text(detail)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Warning. \(title)", comment: "kind:accessibility-label · Restore previous screenshots, changes not pushed"))
            .accessibilityValue(Text(detail))
            Button(String(localized: "See Them…", comment: "kind:button · the changes a restore drops, in Review & Push"), action: onSee)
                .secondaryButton()
                .buttonBorderShape(.capsule)
                .fixedSize()
                .accessibilityIdentifier("restore.seeLost")
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.warnTint, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("restore.lost")
    }
}
