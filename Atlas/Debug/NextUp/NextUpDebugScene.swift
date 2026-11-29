//
//  NextUpDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The card on an Overview-wide page; each action says what it would do.
struct NextUpDebugScene: View {
    let id: String
    @State private var lastAction = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                NextUpCardContent(
                    state: state, footer: footer,
                    emptyText: "1.2.2 is live and every suggestion is decided. Results keep reading what you changed.",
                    perform: { lastAction = "\($0)" }, tryAgain: { lastAction = "Try Again" }
                )
                Text(lastAction)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("nextUpScene.lastAction")
            }
            .padding(EdgeInsets(top: Spacing.medium, leading: Spacing.xLarge, bottom: Spacing.xxLarge, trailing: Spacing.xLarge))
            .frame(maxWidth: 1080)
        }
        .frame(minWidth: 860, minHeight: 560)
        .background(Palette.window)
        .navigationTitle("Alba · Overview")
    }

    private var state: NextUpCardState {
        switch id {
        case "nu-load": .loading(appName: NextUpDebugData.appName)
        case "nu-empty": .ready(NextUpSnapshot(appName: NextUpDebugData.appName, entries: []))
        case "nu-err": .failed(NextUpDebugData.snapshot, listedAt: NextUpDebugData.now)
        case "nu-more": .ready(NextUpDebugData.moreSnapshot)
        default: .ready(NextUpDebugData.snapshot)
        }
    }

    private var footer: String {
        id == "nu-free" ? NextUpSnapshot.freeFooter(appName: NextUpDebugData.appName, appCount: 5) : NextUpSnapshot.footer
    }
}
#endif
