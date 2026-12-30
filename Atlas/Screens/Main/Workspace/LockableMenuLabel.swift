//
//  LockableMenuLabel.swift
//  Atlas
//

import SwiftUI

/// A menu item that can be off, with why under its title.
struct LockableMenuLabel: View {
    let title: String
    let systemImage: String
    /// Why it's off; nil while it's on.
    let reason: String?

    var body: some View {
        Label {
            Text(title)
            if let reason { Text(reason) }
        } icon: {
            Image(systemName: systemImage)
        }
    }
}
