//
//  SampleAppMenu.swift
//  Atlas
//

import SwiftUI

/// The app card's menu in the Sample App (README-DS §29): Lumen Journal,
/// the way to the person's own apps, Start Over and Close. No Add App… and
/// no accounts: they're about App Store Connect.
struct SampleAppMenu: View {
    let app: StoreApp?
    let indicators: (StoreApp) -> AppIndicators
    /// "Back to Habitat" next to an account; nil without one.
    let backTitle: String?
    let onSelectApp: () -> Void
    let onConnect: () -> Void
    let onStartOver: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(SampleText.menuTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.label2)
                .padding(.horizontal, Spacing.medium)
                .padding(.top, 10)
                .padding(.bottom, Spacing.xSmall)
                .accessibilityAddTraits(.isHeader)
            if let app {
                AppSwitcherRow(app: app, indicators: indicators(app), isCurrent: true, isLocked: false, action: onSelectApp)
                    .padding(.horizontal, Spacing.xSmall)
                    .accessibilityIdentifier("sidebar.app.\(app.id)")
            }
            Divider()
                .padding(.vertical, Spacing.xxSmall)
            VStack(spacing: 0) {
                if let backTitle {
                    SampleMenuItem(title: SampleText.startOver, action: onStartOver)
                        .accessibilityIdentifier("sample.startOver")
                    SampleMenuItem(title: backTitle, action: onClose)
                        .accessibilityIdentifier("sample.back")
                } else {
                    SampleMenuItem(title: SampleText.connect, action: onConnect)
                        .accessibilityIdentifier("sample.connect")
                    SampleMenuItem(title: SampleText.startOver, action: onStartOver)
                        .accessibilityIdentifier("sample.startOver")
                    SampleMenuItem(title: SampleText.close, action: onClose)
                        .accessibilityIdentifier("sample.close")
                }
            }
            .padding(.horizontal, Spacing.xSmall)
            .padding(.bottom, Spacing.xSmall)
        }
        .frame(width: 280)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sidebar.appMenu")
    }
}
