//
//  SetupStepTitle.swift
//  Atlas
//

import SwiftUI

/// The title of a first-run step, under the compact welcome header: the
/// step (or what the sheet is for), the title and one line on what it's
/// for, which goes away in a short window.
struct SetupStepTitle: View {
    var eyebrow: String?
    let title: Text
    var subtitle: Text?
    var isShort = false
    /// "connect" gives `connect.step`, `connect.title`, `connect.subtitle`.
    let identifier: String
    var eyebrowIdentifier: String?

    /// How wide the line under the title gets.
    private static let subtitleWidth: CGFloat = 560

    var body: some View {
        VStack(spacing: Spacing.xxSmall) {
            if let eyebrow {
                Text(eyebrow)
                    .atlasTextStyle(.subheadline)
                    .fontWeight(.semibold)
                    .textCase(.uppercase)
                    .foregroundStyle(Palette.accentText)
                    .accessibilityIdentifier(eyebrowIdentifier ?? "\(identifier).step")
            }
            title
                .atlasTextStyle(isShort ? .title1 : .largeTitle)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("\(identifier).title")
            if let subtitle, !isShort {
                subtitle
                    .atlasTextStyle(.title3)
                    .fontWeight(.regular)
                    .foregroundStyle(Palette.label2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: Self.subtitleWidth)
                    .accessibilityIdentifier("\(identifier).subtitle")
            }
        }
        .frame(maxWidth: .infinity)
    }
}
