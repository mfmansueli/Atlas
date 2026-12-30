//
//  ResultsDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Restore…'s sheet or the three notifications, on a plain page.
struct ResultsDebugScene: View {
    let id: String
    @State private var lastAction = ""
    @State private var isRestoring = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                if id != "res-restore" {
                    ResultsNoticesDebugList(notices: ResultsDebugData.notices)
                }
                Text(lastAction)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("resultsScene.lastAction")
            }
            .padding(Spacing.xLarge)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 860, minHeight: 560)
        .background(Palette.window)
        .onAppear { isRestoring = id == "res-restore" }
        .sheet(isPresented: $isRestoring) {
            ResultRestoreSheet(plan: ResultRestorePlan(change: ResultsDebugData.screenshotsChange, appName: ResultsDebugData.appName)) {
                lastAction = "Restore Screenshots: queued in Review & Push"
            }
        }
        .navigationTitle(Text(verbatim: "Alba · Analytics"))
    }
}
#endif
