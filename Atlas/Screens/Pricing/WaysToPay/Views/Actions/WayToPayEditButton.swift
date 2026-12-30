//
//  WayToPayEditButton.swift
//  Atlas
//

import SwiftUI

/// A card's Edit….
struct WayToPayEditButton: View {
    let way: WayToPay
    let action: () -> Void

    var body: some View {
        Button(String(localized: "Edit…", comment: "kind:button"), action: action)
            .secondaryButton()
            .accessibilityLabel(Text("Edit \(way.title)", comment: "kind:accessibility-label"))
            .accessibilityIdentifier("waysToPay.\(way.rawValue).edit")
    }
}
