//
//  WriterStep.swift
//  Atlas
//

import SwiftUI

/// "Who writes your suggestions?" (board 113, `co-pick`, `co-api`,
/// `co-apple`, `co-noai`, `co-aioff`, `co-load`): the first run's second
/// step. Three choices in one card, the first one found already chosen;
/// under Apple's model, what it doesn't do.
struct WriterStep: View {
    @Bindable var model: WriterStepModel
    let layout: WelcomeLayout
    let onBack: () -> Void
    let onContinue: () -> Void

    @State private var finishing: Task<Void, Never>?

    var body: some View {
        SetupStepPage(isShort: layout.isShort) {
            SetupStepTitle(
                eyebrow: WriterStepCopy.step, title: Text(WriterStepCopy.title), subtitle: Text(WriterStepCopy.subtitle),
                isShort: layout.isShort, identifier: "setup.writer"
            )
            Card(padding: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    SuggestionWriterRow(
                        writer: .assistant, isSelected: model.selection == .assistant, badge: model.assistantBadge, identifier: Self.identifier
                    ) { model.selection = .assistant }
                    Divider()
                    SuggestionWriterRow(writer: .apiKey, isSelected: model.selection == .apiKey, identifier: Self.identifier) {
                        model.selection = .apiKey
                    }
                    Divider()
                    AppleWriterRow(state: model.apple.state, isSelected: model.selection == .apple, identifier: Self.identifier) {
                        model.selection = .apple
                    }
                    if model.selection == .apiKey {
                        Divider()
                        WriterKeyField(model: model)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(WriterStepCopy.title))
            if model.selection == .apple, model.apple.state == .ready {
                QuietNote(title: WriterStepCopy.limitsTitle, message: WriterStepCopy.limits)
                    .accessibilityIdentifier("setup.writer.limits")
            }
        } footer: {
            SetupStepFooter(note: model.selection == .apiKey ? WriterStepCopy.keyNote : WriterStepCopy.note) {
                Button("Back") {
                    finishing?.cancel()
                    onBack()
                }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("setup.back")
                Button("Continue") {
                    finishing = Task { if await model.finish() { onContinue() } }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(!model.canContinue)
                .accessibilityIdentifier("setup.continue")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("setup.writer.view")
    }

    static let identifier = "setup.writer"
}
