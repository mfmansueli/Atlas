//
//  PageTestRunningContent.swift
//  Atlas
//

import SwiftUI

/// A running test (te-run): where its results are, the versions with Use
/// Version B…, and Stop Test…. Apple shares no results with other apps, so
/// nothing here says which version does better.
struct PageTestRunningContent: View {
    let model: PageTestModel
    let test: PageTestAtApple
    let isCompact: Bool

    @Environment(\.openURL) private var openURL

    var body: some View {
        PageTestNote(
            title: String(localized: "Results are only in App Store Connect", comment: "kind:title · page test"),
            detail: String(
                localized: "Apple doesn’t give them to other apps. Wait for “Performing better” there before you choose.",
                comment: "kind:description · page test; “Performing better” is App Store Connect’s own label"
            )
        ) {
            Button(String(localized: "Open Results", comment: "kind:button · page test, in App Store Connect")) {
                let url = AppStoreConnectWebPage.pageTests(appID: model.app.id)
                if !SampleGuide.stops(url) { openURL(url) }
            }
            .buttonStyle(.bordered)
            .accessibilityHint(Text("Opens App Store Connect in your browser", comment: "kind:hint"))
            .accessibilityIdentifier("pageTest.results")
        }
        PageTestCardGrid(model: model, isCompact: isCompact) { card in
            Button(String(localized: "Use \(card.title)…", comment: "kind:button · page test, “Use Version B…”")) { model.sheet = .use(card.id) }
                .buttonStyle(.bordered)
                .disabled(model.isActing)
                .accessibilityIdentifier("pageTest.use.\(card.id)")
        }
        Card(padding: 0) {
            PageTestRow(
                title: String(localized: "Stop the test", comment: "kind:label · page test"),
                detail: String(localized: "Everyone goes back to your page now. Nothing else changes.", comment: "kind:description · page test"), isLast: true
            ) {
                Button(String(localized: "Stop Test…", comment: "kind:button · page test")) { model.sheet = .confirm(.stop) }
                    .buttonStyle(.bordered)
                    .disabled(model.isActing)
                    .accessibilityIdentifier("pageTest.stop")
            }
        }
    }
}
