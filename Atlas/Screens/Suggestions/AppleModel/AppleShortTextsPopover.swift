//
//  AppleShortTextsPopover.swift
//  Atlas
//

import SwiftUI

/// Before Apple's model writes: which text, in how many languages, which
/// ones it leaves out, and Write. It counts the languages as they're done.
struct AppleShortTextsPopover: View {
    let model: AppleShortTextsModel
    let onWrite: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(model.title)
                .atlasTextStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(model.intro)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            if let leftOutText = model.leftOutText {
                Label(leftOutText, systemImage: "minus")
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("appleTexts.leftOut")
            }
            footer
        }
        .padding(Spacing.large)
        .frame(width: Metrics.appleTextsPopoverWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appleTexts.popover")
    }

    @ViewBuilder
    private var footer: some View {
        if let progressText = model.progressText {
            status(progressText, spins: true)
        } else if let waitingText = model.waitingText {
            status(waitingText, spins: model.center.state == .gettingReady)
        } else {
            HStack(spacing: Spacing.xSmall) {
                Spacer()
                cancel
                Button(action: onWrite) {
                    Text("Write", comment: "kind:button · Store Page, Apple’s model writes the promotional texts")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!model.canWrite)
                .accessibilityIdentifier("appleTexts.write")
            }
            .controlSize(.regular)
        }
    }

    private func status(_ text: String, spins: Bool) -> some View {
        HStack(spacing: Spacing.small) {
            if spins {
                ProgressView()
                    .controlSize(.small)
            }
            Text(text)
                .atlasTextStyle(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("appleTexts.status")
            if model.center.state == .off {
                Button("Open System Settings", action: AppleModelCenter.openSystemSettings)
                    .controlSize(.regular)
                    .accessibilityIdentifier("appleTexts.openSystemSettings")
            }
            cancel
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var cancel: some View {
        Button("Cancel", action: onCancel)
            .keyboardShortcut(.cancelAction)
            .controlSize(.regular)
            .accessibilityIdentifier("appleTexts.cancel")
    }
}
