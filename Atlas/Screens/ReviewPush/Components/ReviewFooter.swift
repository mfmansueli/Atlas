//
//  ReviewFooter.swift
//  Atlas
//

import SwiftUI

/// Discard All on the left; what options will do ("2 declarations publish
/// immediately when pushed"), the request estimate, Cancel, Push Selected
/// and Push n Changes on the right.
struct ReviewFooter: View {
    let viewModel: ReviewPushViewModel
    let onDiscardAll: () -> Void
    let onCancel: () -> Void
    let onPush: ([PendingChange]) -> Void

    var body: some View {
        ReviewSheetFooter {
            Button("Discard All", role: .destructive, action: onDiscardAll)
                .buttonStyle(.borderless)
                .foregroundStyle(viewModel.canDiscardAll ? Palette.err : Palette.label3)
                .disabled(!viewModel.canDiscardAll)
                .accessibilityIdentifier("review.discardAll")
        } sentence: {
            SampleFooterLine()
            ForEach(viewModel.optionFootnotes, id: \.self) { footnote in
                Text(footnote)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
                    .accessibilityIdentifier("review.optionFootnote")
            }
            if !viewModel.pushableChanges.isEmpty {
                Text(viewModel.estimate.text)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
            }
        } buttons: {
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
            Button("Push Selected") { onPush(viewModel.selectedPushableChanges) }
                .disabled(viewModel.selectedPushableChanges.isEmpty)
                .accessibilityIdentifier("review.pushSelected")
            Button(pushAllTitle) { onPush(viewModel.pushableChanges) }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(viewModel.pushableChanges.isEmpty)
                .accessibilityIdentifier("review.pushAll")
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }

    private var pushAllTitle: String {
        let count = viewModel.pushCount(of: viewModel.pushableChanges)
        if let section = viewModel.scope.section { return ReviewPushViewModel.pushTitle(count, from: section) }
        return count == 1 ? String(localized: "Push 1 Change") : String(localized: "Push \(count) Changes")
    }
}
