//
//  OverviewLinkSheet.swift
//  Atlas
//

import SwiftUI

/// "Fix the Privacy Policy link": the address and whether it opens. Save
/// Link puts it in Review & Push for every language that used the old one.
struct OverviewLinkSheet: View {
    @Bindable var model: OverviewLinkModel
    let onSave: (OverviewLinkFix, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @FocusState private var isEditing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(model.fix.sheetTitle)
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("link.title")
                Text(explanation)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                TextField(String(localized: "Address", comment: "kind:label · the link sheet"), text: $model.text, prompt: Text(verbatim: "https://"))
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.large)
                    .focused($isEditing)
                    .accessibilityLabel(Text(String(localized: "Address", comment: "kind:label · the link sheet")))
                    .accessibilityIdentifier("link.field")
                status
            }
            HStack(spacing: Spacing.small) {
                Spacer()
                Button(String(localized: "Cancel")) { dismiss() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("link.cancel")
                Button(String(localized: "Save Link", comment: "kind:button · the link sheet")) {
                    onSave(model.fix, model.address)
                    dismiss()
                }
                .primaryButton(isDefault: true)
                .disabled(!model.canSave)
                .accessibilityIdentifier("link.save")
            }
        }
        .padding(Spacing.xxLarge)
        .frame(width: Metrics.questionSheetWidth)
        .onAppear { isEditing = true }
        .task(id: model.text) { await model.checkAddress() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("link.sheet")
    }

    private var explanation: String {
        model.fix.locales.count > 1
            ? String(
                localized: "It changes in \(model.fix.locales.count) languages. You check it in Review & Push before it’s sent.",
                comment: "kind:description · the link sheet"
            )
            : String(localized: "You check it in Review & Push before it’s sent.", comment: "kind:description · the link sheet")
    }

    /// Its line is always there, so checking never moves the buttons.
    private var status: some View {
        HStack(spacing: Spacing.xSmall) {
            switch model.check {
            case .none: EmptyView()
            case .checking: ProgressView().controlSize(.small)
            case .opens: Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.ok)
            case .notAnAddress, .notFound, .noAnswer: Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Palette.warnMark)
            }
            Text(model.line.isEmpty ? " " : model.line)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .atlasTextStyle(.callout)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("link.status")
    }
}
