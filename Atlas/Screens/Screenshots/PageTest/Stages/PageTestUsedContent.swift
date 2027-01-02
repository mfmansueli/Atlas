//
//  PageTestUsedContent.swift
//  Atlas
//

import SwiftUI

/// After a version was used (te-done): what's left to do for its icon, the
/// test as it was, and a new one.
struct PageTestUsedContent: View {
    let model: PageTestModel
    let test: PageTestAtApple
    let version: PageTestVersionAtApple
    let isCompact: Bool

    var body: some View {
        if let request = model.makeDefaultIconRequest(for: version, in: test) {
            PageTestNote(
                title: String(localized: "One thing left: the icon", comment: "kind:title · page test"),
                detail: String(
                    localized: "To use \(test.title(of: version))’s icon for everyone, make it the default in your next build.",
                    comment: "kind:description · page test; the variable is “Version B”"
                )
            ) {
                Button { ChangeAppStore.shared.present(request) } label: {
                    AIStartLabel(String(localized: "Change the App…", comment: "kind:button"))
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("pageTest.changeApp")
            }
        }
        PageTestCardGrid(model: model, isCompact: isCompact)
        HStack {
            Spacer(minLength: 0)
            Button(String(localized: "New Page Test", comment: "kind:button · page test, after one that is over")) { model.startAnother() }
                .secondaryButton()
                .accessibilityIdentifier("pageTest.new")
        }
    }
}
