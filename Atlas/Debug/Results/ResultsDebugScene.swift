//
//  ResultsDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// One of board 98's states on an Overview-wide page; each button says
/// what it would do in a line under the card.
struct ResultsDebugScene: View {
    let id: String
    @State private var lastAction = ""
    @State private var kept: Set<String> = []
    @State private var showsToast = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                content
                Text(lastAction)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("resultsScene.lastAction")
            }
            .padding(EdgeInsets(top: Spacing.medium, leading: Spacing.xLarge, bottom: Spacing.xxLarge, trailing: Spacing.xLarge))
            .frame(maxWidth: 1080)
        }
        .frame(minWidth: 860, minHeight: 560)
        .background(Palette.window)
        .overlay(alignment: .bottom) { toast }
        .navigationTitle("Alba · Overview")
    }

    @ViewBuilder
    private var content: some View {
        switch id {
        case "res-det":
            ResultDetailSheet(
                entry: ResultsDebugData.screenshotsWorse, series: ResultsDebugData.screenshotsSeries, appName: ResultsDebugData.appName, actions: actions
            )
            .background(Palette.window)
        case "res-restore":
            ResultRestoreSheet(plan: ResultRestorePlan(change: ResultsDebugData.screenshotsChange, appName: ResultsDebugData.appName)) {
                lastAction = "Restore Screenshots: queued in Review & Push"
            }
        case "res-notif":
            ResultsNoticesDebugList(notices: ResultsDebugData.notices)
        default:
            ResultsCardContent(state: state, actions: actions, tryAgain: { lastAction = "Try Again" })
        }
    }

    private var state: ResultsCardState {
        let entries = ResultsDebugData.entries.map(applyingKept)
        switch id {
        case "res-load": return .loading
        case "res-empty": return .ready([])
        case "res-err":
            return .failed(entries, shownDay: ResultsDebugData.day(-1), details: "The request timed out. (NSURLErrorDomain −1001)")
        case "res-final": return .ready([applyingKept(ResultsDebugData.screenshotsFinal)])
        case "res-big": return .ready(ResultsDebugData.bigEntries.map(applyingKept))
        case "res-push": return .ready([ResultsDebugData.subtitleWaiting, ResultsDebugData.priceEarly])
        default: return .ready(entries)
        }
    }

    private func applyingKept(_ entry: ResultEntry) -> ResultEntry {
        var entry = entry
        if kept.contains(entry.id) {
            entry.isKept = true
            entry.canRestore = false
        }
        return entry
    }

    private var actions: ResultRowActions {
        ResultRowActions(
            keep: { kept.insert($0.id); lastAction = "Keep: \($0.change.title)" },
            restore: { lastAction = "Restore…: \($0.change.title)" },
            details: { lastAction = "Show Details: \($0.change.title)" },
            submit: { lastAction = "Submit for Review…" },
            showOthers: { lastAction = "Show: Analytics → After Changes" },
            openPricing: { lastAction = "Open Pricing Results" }
        )
    }

    @ViewBuilder
    private var toast: some View {
        if id == "res-push", showsToast {
            ActionToast(
                message: ToastMessage(text: "Pushed 6 changes. 4 go live after 1.2.2’s review.", actionTitle: "Show in Activity"),
                onAction: { lastAction = "Show in Activity" },
                onDismiss: { showsToast = false }
            )
            .padding(.bottom, Spacing.xLarge)
        }
    }
}
#endif
