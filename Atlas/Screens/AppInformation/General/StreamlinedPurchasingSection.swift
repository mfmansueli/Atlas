//
//  StreamlinedPurchasingSection.swift
//  Atlas
//

import SwiftUI

/// Streamlined purchasing: one switch, with what changes for people who
/// buy a subscription the App Store shows (a win-back offer, a promoted
/// one). Off, Apple needs an approved version that finishes the purchase.
struct StreamlinedPurchasingSection: View {
    let viewModel: AppInformationViewModel
    let isOn: Bool

    static let identifier = "appInformation.general.streamlinedPurchasing"

    var body: some View {
        AppInformationFormSection(title: String(localized: "Subscriptions")) {
            AppInformationFormRow(label: title, detail: change, whereShown: isOn ? nil : needs) {
                Toggle(title, isOn: Binding(get: { isOn }, set: { viewModel.setStreamlinedPurchasing($0) }))
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .accessibilityHint(Text(change))
                    .accessibilityIdentifier(Self.identifier)
            }
            AppInformationFieldSuggestions(viewModel: viewModel, field: .streamlinedPurchasing)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("\(Self.identifier).section")
    }

    private var title: String {
        String(localized: "Streamlined purchasing", comment: "kind:field-label · App Information, General")
    }

    private var change: String {
        isOn
            ? String(
                localized: "People buy subscriptions on the App Store, without opening your app.",
                comment: "kind:hint · streamlined purchasing is on"
            )
            : String(localized: "The App Store sends people to your app to finish subscribing.", comment: "kind:hint · streamlined purchasing is off")
    }

    private var needs: String {
        String(
            localized: "Your latest approved version must handle it with StoreKit’s PurchaseIntent.",
            comment: "kind:hint · streamlined purchasing is off; PurchaseIntent is Apple’s API, not translated"
        )
    }
}

#Preview {
    StreamlinedPurchasingSection(
        viewModel: AppInformationViewModel(app: SampleApps.lumen, services: SampleAppInformationServices(), queue: ChangeQueue()),
        isOn: false
    )
    .frame(width: 600)
    .padding()
}
