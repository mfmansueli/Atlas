//
//  ConnectKeyRoleBanner.swift
//  Atlas
//

import SwiftUI

/// App Store Connect refused the key for its role (403) on the found-key
/// form (board 102, `h-err`): amber, never purple, with what to make
/// instead, and Apple's answer under Show Details (AppleErrorCopy: the
/// code only in the details).
struct ConnectKeyRoleBanner: View {
    /// An own key has no role to choose: an Admin gives its owner access.
    var kind: AppStoreConnectKeyKind = .team
    @State private var showsDetails = false
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: StatusSymbol.needsYou.symbol)
                .foregroundStyle(Palette.warnMark)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(FoundKeyCopy.roleTitle)
                    .atlasTextStyle(.headline)
                Text(kind == .individual ? KeyCheckFailure.roleTooLow.message(for: kind) : FoundKeyCopy.roleMessage)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                if showsDetails {
                    Text(FoundKeyCopy.roleDetails)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .textSelection(.enabled)
                        .accessibilityIdentifier("connect.error.details")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(showsDetails ? String(localized: "Hide Details") : String(localized: "Show Details")) {
                showsDetails.toggle()
            }
            .plainButton()
            .accessibilityIdentifier("connect.error.showDetails")
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.warnTint, in: shape)
        .overlay {
            if contrast == .increased { shape.strokeBorder(Palette.warn, lineWidth: 1) }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("connect.error")
    }
}

#Preview {
    ConnectKeyRoleBanner()
        .padding()
        .frame(width: 620)
}
