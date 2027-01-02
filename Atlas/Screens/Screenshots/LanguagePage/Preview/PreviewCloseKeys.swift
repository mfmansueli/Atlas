//
//  PreviewCloseKeys.swift
//  Atlas
//

import SwiftUI

/// Space and Esc as key equivalents, so they close Preview's sheet
/// whichever control has the keyboard focus (a focused segmented control
/// would otherwise take Space).
struct PreviewCloseKeys: View {
    let close: () -> Void

    var body: some View {
        ZStack {
            Button(String(localized: "Close", comment: "kind:button"), action: close)
                .keyboardShortcut(.space, modifiers: [])
            Button(String(localized: "Close", comment: "kind:button"), action: close)
                .keyboardShortcut(.cancelAction)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}
