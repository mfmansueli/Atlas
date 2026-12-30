//
//  WriterKeyField.swift
//  Atlas
//

import SwiftUI

/// "Anthropic key  or choose another provider" (board 113, `co-api`): the
/// provider and its key, under the three choices in the same card.
struct WriterKeyField: View {
    @Bindable var model: WriterStepModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                Text(WriterStepCopy.keyLabel(model.vendor))
                    .atlasTextStyle(.headline)
                Menu(WriterStepCopy.otherProvider) {
                    Picker(WriterStepCopy.otherProvider, selection: $model.vendor) {
                        ForEach(AIProviderVendor.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .atlasTextStyle(.callout)
                .accessibilityIdentifier("setup.writer.provider")
            }
            SecureField(WriterStepCopy.keyLabel(model.vendor), text: $model.key, prompt: Text(verbatim: prompt))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .atlasTextStyle(.body)
                .monospaced()
                .disabled(model.isChecking)
                .accessibilityIdentifier("setup.writer.key")
            if model.isChecking {
                HStack(spacing: Spacing.xSmall) {
                    ProgressView()
                        .controlSize(.mini)
                    Text("Checking the key…")
                }
                .atlasTextStyle(.footnote)
                .foregroundStyle(Palette.label2)
            } else if let error = model.errorText {
                InlineMessage.error(error)
                    .accessibilityIdentifier("setup.writer.keyError")
            }
        }
    }

    /// "sk-ant-…", or dots over a key saved before.
    private var prompt: String {
        model.hasSavedKey ? "••••••••••••••••••••" : "\(model.vendor.keyPrefix.prefix(7))…"
    }
}
