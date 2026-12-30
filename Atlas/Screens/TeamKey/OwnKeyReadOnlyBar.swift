//
//  OwnKeyReadOnlyBar.swift
//  Atlas
//

import SwiftUI

/// One sentence on top of a page once Apple refused a change made with the
/// person's own key (README-DS §27): what's there is to read. Nothing the
/// rest of the time. The API doesn't say a key's role, so it can't be said
/// before the first refusal.
struct OwnKeyReadOnlyBar: View {
    let section: AppWorkspaceSection
    /// Nil in previews and scenes without a key.
    @Environment(AppSession.self) private var session: AppSession?

    var body: some View {
        if let roles = OwnKeyRefusals.shared.rolesToChange(section, keyID: session?.credentials?.keyID) {
            HStack(spacing: Spacing.small) {
                Image(systemName: "lock")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityHidden(true)
                Text(NeedsTeamKeyCopy.readOnly(roles))
                    .atlasTextStyle(.callout)
                    // Not a fixed height: above a page's scroll view it
                    // would set how short the window can get.
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner))
            .padding(.horizontal, Spacing.large)
            .padding(.top, Spacing.small)
            // In Pricing the page scrolls under it.
            .background(Palette.content)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("ownKey.readOnly")
        }
    }
}
