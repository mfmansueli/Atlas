//
//  OverviewRejectionSheet.swift
//  Atlas
//

import SwiftUI

/// Where App Review's message is pasted: Apple doesn't send it to apps like
/// Atlas, so the card never guesses the reason.
struct OverviewRejectionSheet: View {
    let version: String
    let client: String
    let onSend: (String) -> Void
    let onOpenAppStoreConnect: () -> Void

    @State private var message = ""
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isEditing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(String(localized: "Paste Apple’s message about \(version)", comment: "kind:sheet-title · after a rejection"))
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("rejection.title")
                Text(String(
                    localized: "In App Store Connect, open App Review and copy the whole message. \(client.asSubject) reads it and suggests what to fix.",
                    comment: "kind:description · the sheet for App Review’s message"
                ))
                .atlasTextStyle(.body)
                .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            TextEditor(text: $message)
                .atlasTextStyle(.body)
                .scrollContentBackground(.hidden)
                .padding(Spacing.small)
                .frame(height: Metrics.rejectionMessageHeight)
                .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Palette.separator, lineWidth: 1) }
                .focused($isEditing)
                .accessibilityLabel(Text(String(localized: "Apple’s message", comment: "kind:label · a Claude Code run that reads App Review’s message")))
                .accessibilityIdentifier("rejection.message")
            HStack(spacing: Spacing.small) {
                Button(String(localized: "Open App Store Connect"), action: onOpenAppStoreConnect)
                    .plainButton()
                    .accessibilityIdentifier("rejection.appStoreConnect")
                Spacer(minLength: Spacing.small)
                Button(String(localized: "Cancel")) { dismiss() }
                    .secondaryButton()
                    .fixedSize()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("rejection.cancel")
                Button(String(localized: "Suggest Fixes", comment: "kind:button · the sheet for App Review’s message")) {
                    onSend(trimmed)
                    dismiss()
                }
                .primaryButton()
                .fixedSize()
                .disabled(trimmed.isEmpty)
                .accessibilityIdentifier("rejection.send")
            }
        }
        .padding(Spacing.xxLarge)
        .frame(width: Metrics.questionSheetWidth)
        .onAppear { isEditing = true }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("rejection.sheet")
    }

    private var trimmed: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
