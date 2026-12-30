//
//  PushProgressFooter.swift
//  Atlas
//

import SwiftUI

/// The bottom of every push's progress. While it runs: Cancel Remaining
/// (what's in flight finishes) and Minimize (Esc) to keep working, the
/// toolbar's Review & Push showing how far it got. Once it's over: Retry
/// Failed, View Results after a price change, Submit for Review… after a
/// version's texts went, Show in Activity (the push that just ended,
/// highlighted in Review & Push's Activity) and Done.
struct PushProgressFooter: View {
    let summary: PushProgressSummary
    /// Under Done: "Retry sends only the failed ones.", "Live on the App
    /// Store once version 1.4 is released.", or nothing.
    let doneNote: String
    /// Cancel Remaining's help: why it's safe for screenshots.
    let cancelHelp: String?
    /// The push changed prices or an offer Results reads
    /// (`PushController.hasResults`): View Results shows.
    let changedPrices: Bool
    let onCancelRemaining: () -> Void
    let onMinimize: () -> Void
    let onRetryFailed: () -> Void
    let onViewResults: () -> Void
    let onShowInActivity: () -> Void
    let onDone: () -> Void
    /// Submit for Review…: nil unless the version's texts went and it can
    /// be submitted.
    var onSubmit: (() -> Void)?

    var body: some View {
        ReviewSheetFooter(sentenceAlignment: .leading) {
            EmptyView()
        } sentence: {
            if !sentence.isEmpty {
                Text(sentence)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
        } buttons: {
            if summary.isRunning {
                Button("Cancel Remaining", action: onCancelRemaining)
                    .disabled(summary.isCancelling)
                    .help(cancelHelp.map { Text($0) } ?? Text("What’s on its way finishes; the rest stays in Review & Push."))
                    .accessibilityIdentifier("push.cancelRemaining")
                Button("Minimize", action: onMinimize)
                    .keyboardShortcut(.cancelAction)
                    .help("Keep working while this runs (Esc)")
                    .accessibilityIdentifier("push.minimize")
            } else {
                if summary.failedCount > 0 {
                    Button("Retry Failed", action: onRetryFailed)
                        .accessibilityIdentifier("push.retryFailed")
                }
                if changedPrices {
                    Button("View Results", action: onViewResults)
                        .accessibilityIdentifier("push.viewResults")
                }
                if let onSubmit {
                    // Secondary (README-DS §4): Done stays the filled one.
                    Button(String(localized: "Submit for Review…"), action: onSubmit)
                        .accessibilityIdentifier("push.submitForReview")
                }
                // Secondary (README-DS §4): beside Done, never filled.
                if !summary.isSample {
                    Button(String(localized: "Show in Activity", comment: "kind:button · the push sheet's last step"), action: onShowInActivity)
                        .accessibilityIdentifier("push.showInActivity")
                }
                Button("Done", action: onDone)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("push.done")
            }
        }
    }

    private var sentence: String {
        if summary.isSample { return SampleText.nothingReachesApple }
        return summary.isRunning ? String(localized: "Minimize to keep working. Review & Push at the bottom shows progress.") : doneNote
    }
}
