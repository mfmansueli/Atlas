//
//  ProductPageLinkCard.swift
//  Atlas
//

import AppKit
import SwiftUI

/// The page's link (Copy, Open), whether it's visible on the App Store,
/// and its deep link with Atlas's check. Links read left to right in every
/// language.
struct ProductPageLinkCard: View {
    @Bindable var viewModel: ProductPagesViewModel
    let page: ProductPage

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            link
            Divider()
            visible
            Divider()
            deepLink
        }
        .padding(Spacing.medium)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pages.linkCard")
    }

    // MARK: - Link

    private var link: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            label("Link")
            if let url = page.url {
                HStack(spacing: Spacing.small) {
                    Text(verbatim: url.absoluteString)
                        .font(.callout.monospaced())
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("pages.link.url")
                    Button("Copy") {
                        guard let url = viewModel.copyLink(of: page) else { return }
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(url.absoluteString, forType: .string)
                    }
                    .accessibilityLabel(Text("Copy link"))
                    .accessibilityIdentifier("pages.link.copy")
                    Button("Open") { openURL(url) }
                        .accessibilityLabel(Text("Open the page on the App Store"))
                        .accessibilityIdentifier("pages.link.open")
                }
                .controlSize(.regular)
                .environment(\.layoutDirection, .leftToRight)
                if !page.isDraft { ProductPageCampaignLinkButton(viewModel: viewModel, page: page) }
            } else {
                Text("Apple makes the link on the first push.")
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("pages.link.none")
            }
        }
    }

    // MARK: - Visible

    private var visible: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Visible on the App Store")
                    .font(.callout.weight(.medium))
                Text(visibleDetail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle(
                "Visible on the App Store",
                isOn: Binding { isVisibleOrWillBe } set: { isOn in
                    if page.state.isApproved { viewModel.setVisible(isOn) } else { viewModel.setVisibleWhenApproved(isOn, page: page) }
                }
            )
            .toggleStyle(.switch)
            .labelsHidden()
            .disabled(!canToggle)
            .accessibilityIdentifier("pages.visible")
        }
    }

    /// Before the page is approved, the switch says what happens then.
    private var isVisibleOrWillBe: Bool {
        page.state.isApproved ? viewModel.isVisible(page) : viewModel.makesVisibleWhenApproved(page)
    }

    private var canToggle: Bool {
        viewModel.canChange && !page.isDraft
    }

    private var visibleDetail: String {
        guard !page.isDraft else {
            return String(
                localized: "Push the page first. It stays hidden until Apple approves it.", comment: "kind:description · a custom product page’s Visible switch"
            )
        }
        guard page.state.isApproved else {
            return viewModel.makesVisibleWhenApproved(page)
                ? String(localized: "It shows once Apple approves it.", comment: "kind:description · a custom product page’s Visible switch")
                : String(localized: "Turn it on to show the page once Apple approves it.", comment: "kind:description · a custom product page’s Visible switch")
        }
        return viewModel.isVisible(page)
            ? String(localized: "People with the link, and searches for its keywords, see this page.")
            : String(localized: "The link opens the default page, and searches no longer lead here.")
    }

    // MARK: - Deep link

    private var deepLink: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            label("Deep link")
            let check = viewModel.deepLinkCheck(for: page)
            TextField(
                "Deep link",
                text: Binding { viewModel.deepLink(of: page) } set: { viewModel.editDeepLink($0) },
                prompt: Text(verbatim: placeholder(check))
            )
            .textFieldStyle(.roundedBorder)
            .font(.callout.monospaced())
            .autocorrectionDisabled()
            .environment(\.layoutDirection, .leftToRight)
            .disabled(!viewModel.canEdit(page))
            .accessibilityIdentifier("pages.deepLink")
            checkLine(check.result)
                .accessibilityIdentifier("pages.deepLink.check")
        }
    }

    private func placeholder(_ check: ProductPageDeepLinkCheck) -> String {
        if let domain = check.domains.first { return "https://\(domain)/…" }
        if let scheme = check.schemes.first { return "\(scheme)://…" }
        return "https://…"
    }

    @ViewBuilder
    private func checkLine(_ result: ProductPageDeepLinkCheck.Result) -> some View {
        switch result {
        case .empty:
            Text("Optional. Where people who have \(viewModel.app.name) land when they tap Open.")
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        case let .fine(message):
            InlineMessage(text: message, systemImage: "checkmark.circle.fill", tint: Palette.decrease)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        case let .incomplete(message):
            InlineMessage(text: message, systemImage: "exclamationmark.circle.fill", tint: Palette.err)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        case let .unfamiliar(message):
            InlineMessage.warning(message)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func label(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.label2)
    }
}
