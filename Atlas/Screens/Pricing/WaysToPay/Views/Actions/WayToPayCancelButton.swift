//
//  WayToPayCancelButton.swift
//  Atlas
//

import SwiftUI

/// A card's Cancel the Change…, for prices App Store Connect has for a later
/// day. It asks first.
struct WayToPayCancelButton: View {
    let way: WayToPay
    let action: () -> Void

    var body: some View {
        Button(String(localized: "Cancel the Change…", comment: "kind:button"), action: action)
            .destructiveButton()
            .accessibilityIdentifier("waysToPay.\(way.rawValue).cancelChange")
    }
}
