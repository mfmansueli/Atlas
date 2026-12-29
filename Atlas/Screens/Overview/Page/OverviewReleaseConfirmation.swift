//
//  OverviewReleaseConfirmation.swift
//  Atlas
//

import SwiftUI

/// The version card's confirmations, once the version is known.
struct OverviewReleaseConfirmation: ViewModifier {
    let release: ReleaseViewModel?

    func body(content: Content) -> some View {
        if let release {
            content.modifier(ReleaseConfirmation(viewModel: release))
        } else {
            content
        }
    }
}
