//
//  VersionSeeWhyButton.swift
//  Atlas
//

import SwiftUI

/// See Why, in a page's version bar: what Apple still wants changed is on
/// the Overview's version card.
struct VersionSeeWhyButton: View {
    /// The button's identifier is this and its name.
    var identifier = "versionBar"

    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?

    var body: some View {
        Button {
            navigator?.openVersion(submitting: false)
        } label: {
            Text("See Why", comment: "kind:button · a page’s version bar, opens the Overview’s version card after Apple’s answer")
        }
        .secondaryButton()
        .accessibilityIdentifier("\(identifier).seeWhy")
    }
}

#Preview {
    VersionSeeWhyButton()
        .padding()
}
