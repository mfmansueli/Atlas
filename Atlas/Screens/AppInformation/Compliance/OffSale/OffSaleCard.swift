//
//  OffSaleCard.swift
//  Atlas
//

import SwiftUI

/// A reason Apple keeps the app off sale in countries the person chose:
/// where, why, and the page that puts it right. Apple's API takes none of
/// it but the age rating, so the rest opens App Store Connect.
struct OffSaleCard: View {
    let viewModel: AppInformationViewModel
    let notice: OffSaleNotice

    var body: some View {
        ComplianceCard(
            title: notice.title,
            detail: notice.why(appName: viewModel.app.name),
            identifier: "offSale.\(notice.reason.rawValue)",
            status: {
                Pill(
                    text: String(localized: "Not on sale", comment: "kind:pill · a country where Apple keeps the app off sale"),
                    style: notice.reason.isYours ? .warning : .neutral
                )
            },
            content: {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                    Text(notice.countryList ?? "")
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(notice.countryList == nil)
                    action
                }
                .controlSize(.regular)
            }
        )
    }

    @ViewBuilder private var action: some View {
        if let page = notice.reason.page {
            Button(page.title) { viewModel.page = page }
                .help(Text("Opens \(page.title)", comment: "kind:tooltip · a page of App Information"))
                .accessibilityIdentifier("appInformation.compliance.offSale.\(notice.reason.rawValue).open")
        } else {
            ExternalLinkButton(title: String(localized: "Open App Store Connect"), url: viewModel.appStoreConnectComplianceURL)
        }
    }
}
