//
//  FreeAppChoiceView.swift
//  Atlas
//

import SwiftUI

/// Step 2 of 2 of the first run in Free (board 102, scene `h-app`):
/// which of the team's apps Free manages, the most active one picked
/// first. Manage <app> keeps it; Try Pro Free for a Week opens the
/// paywall; Back returns to Connect (or, from Settings, to the app).
/// Shown in Free only with more than one app; Pro never sees it.
struct FreeAppChoiceView: View {
    let choice: FreeAppChoice
    let onManage: (FreeAppOption) -> Void
    let onTryPro: (FreeAppOption) -> Void
    /// Nil hides Back.
    var onBack: (() -> Void)?

    /// The person's pick; until they make one, the preselected app,
    /// which follows the counts as they arrive.
    @State private var pickedID: StoreApp.ID?

    var body: some View {
        GeometryReader { geometry in
            let layout = WelcomeLayout(windowSize: geometry.size)
            VStack(spacing: 0) {
                WelcomeHeader(style: .compact, markSize: layout.compactMarkSize)
                    .frame(height: layout.compactHeaderHeight)
                ScrollView {
                    VStack(spacing: Spacing.large) {
                        title
                        list
                        footer
                    }
                    .frame(maxWidth: ConnectFoundKeyForm.width)
                    .padding(.horizontal, Spacing.xxxLarge)
                    .padding(.vertical, Spacing.xLarge)
                    .frame(maxWidth: .infinity)
                }
                .defaultScrollAnchor(.center, for: .alignment)
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .ignoresSafeArea(.container, edges: .top)
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("freeApp.view")
    }

    private var selectedID: StoreApp.ID? { pickedID ?? choice.preselectedID }

    private var selected: FreeAppOption? {
        choice.options.first { $0.id == selectedID }
    }

    private var title: some View {
        VStack(spacing: Spacing.xxSmall) {
            Text(String(localized: "Step 2 of 2", comment: "kind:label"))
                .atlasTextStyle(.subheadline)
                .fontWeight(.semibold)
                .textCase(.uppercase)
                .foregroundStyle(Palette.accentText)
                .accessibilityIdentifier("freeApp.step")
            Text(String(localized: "Which app is yours to manage on Free?", comment: "kind:title"))
                .atlasTextStyle(.largeTitle)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("freeApp.title")
            Text(String(localized: "Free follows one app fully. Pro follows all of them.", comment: "kind:body"))
                .atlasTextStyle(.title3)
                .fontWeight(.regular)
                .foregroundStyle(Palette.label2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            VStack(spacing: 0) {
                ForEach(Array(choice.options.enumerated()), id: \.element.id) { index, option in
                    if index > 0 { Divider() }
                    FreeAppChoiceRow(
                        option: option, isSelected: option.id == selectedID, isMostActive: option.id == choice.mostActiveID
                    ) {
                        pickedID = option.id
                    }
                }
            }
            .background(Palette.fill1)
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Palette.separator2, lineWidth: 1)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(String(localized: "Apps", comment: "kind:accessibility-label")))
            .accessibilityIdentifier("freeApp.list")
            Text(String(localized: "You can switch apps once a month in Settings.", comment: "kind:hint"))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("freeApp.hint")
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.large) {
            HStack(spacing: Spacing.small) {
                Image(systemName: "checkmark.shield")
                    .foregroundStyle(Palette.label2)
                    .accessibilityHidden(true)
                Text(choice.footer)
                    .atlasTextStyle(.footnote)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: Spacing.small)
            Button(String(localized: "Try Pro Free for a Week", comment: "kind:button")) {
                if let selected { onTryPro(selected) }
            }
            .plainButton()
            .accessibilityIdentifier("freeApp.tryPro")
            if let onBack {
                Button(String(localized: "Back", comment: "kind:button"), action: onBack)
                    .controlSize(.large)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("freeApp.back")
            }
            Button(FreeAppChoice.manageTitle(selected?.name ?? "")) {
                if let selected { onManage(selected) }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(selected == nil)
            .accessibilityIdentifier("freeApp.manage")
        }
    }
}
