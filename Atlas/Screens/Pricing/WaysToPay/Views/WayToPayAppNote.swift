//
//  WayToPayAppNote.swift
//  Atlas
//

import SwiftUI

/// Under a card being set up: people see it only once the app's own code
/// does its part, with Change the App… to ask the assistant for it.
struct WayToPayAppNote: View {
    let way: WayToPay
    let viewModel: PricingViewModel
    let product: PricingProduct

    var body: some View {
        WaysToPayNote(title: title, detail: detail) {
            Button {
                viewModel.changeAppForWay(way, product: product)
            } label: {
                AIStartLabel(String(localized: "Change the App…", comment: "kind:button"))
            }
            .secondaryButton()
            .accessibilityIdentifier("waysToPay.changeApp")
        }
    }

    private var title: String {
        switch way {
        case .monthly: String(localized: "\(viewModel.app.name)’s build comes first", comment: "kind:label · the value is the app’s name")
        case .groups: String(localized: "\(viewModel.app.name) needs a way to sell seats", comment: "kind:label · the value is the app’s name")
        }
    }

    private var detail: String {
        switch way {
        case .monthly:
            String(
                localized: "People see this only with an app built with the iOS 26.5 SDK or later, on iOS 26.4 or later.", comment: "kind:hint"
            )
        case .groups:
            String(localized: "People buy extra seats inside the app. That’s one change in its code.", comment: "kind:hint")
        }
    }
}
