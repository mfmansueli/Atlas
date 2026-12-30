//
//  SubmitContentPage.swift
//  Atlas
//

import SwiftUI

/// The list, or what's inside a review: the groups, the note, what went
/// wrong and the footer, all from `SubmitContent`.
struct SubmitContentPage: View {
    let content: SubmitContent
    /// Why the last Submit didn't go.
    let error: AppleErrorCopy?
    /// "Pushing 4 changes…", while it goes.
    let progress: String?
    let isBusy: Bool
    /// The row the sheet was opened for.
    let firstRowID: String?
    let perform: (SubmitAction) -> Void

    var body: some View {
        SubmitPage(title: content.title, sentence: content.sentence, footer: progress ?? content.footer) {
            ScrollViewReader { reader in
                VStack(alignment: .leading, spacing: Spacing.large) {
                    if let error { problem(error) }
                    if let caution = content.caution { SubmitCautionView(caution: caution, perform: perform) }
                    VStack(alignment: .leading, spacing: Spacing.medium) {
                        ForEach(content.groups) { group in
                            SubmitGroupView(group: group, isLast: group.id == content.groups.last?.id, perform: perform)
                        }
                    }
                    if let note = content.note {
                        SubmitNoteView(note: note, perform: perform)
                    }
                }
                .disabled(isBusy)
                .onAppear { if let firstRowID { reader.scrollTo(firstRowID) } }
            }
        } buttons: {
            HStack(spacing: Spacing.small) {
                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel(Text(progress ?? String(localized: "Working", comment: "kind:loading · Submit sheet")))
                        .accessibilityIdentifier("submit.busy")
                }
                ForEach(content.buttons) { SubmitFooterButton(button: $0, perform: perform) }
                    .disabled(isBusy)
            }
        }
        .onChange(of: content.goingTotal) { _, total in
            if let total { AccessibilityNotification.Announcement(total).post() }
        }
    }

    private func problem(_ error: AppleErrorCopy) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            InlineMessage.warning(error.summary)
                .atlasTextStyle(.callout)
                .accessibilityIdentifier("submit.error")
            if let details = error.details { SuggestionDetailsDisclosure(details: details) }
        }
    }
}
