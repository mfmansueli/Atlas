//
//  EncryptionDeclarationSection.swift
//  Atlas
//

import SwiftUI

/// The encryption declaration, for encryption that isn't exempt: Apple's
/// state and what's still missing, how the app uses encryption for a new
/// one, and its document.
struct EncryptionDeclarationSection: View {
    let viewModel: AppInformationViewModel
    let state: ExportDeclarationState

    static let identifier = "appInformation.export.declaration"

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            AppInformationFormSection(title: String(localized: "Encryption declaration")) {
                AppInformationFormRow(
                    label: String(localized: "Apple’s review", comment: "kind:field-label · Export Compliance, the encryption declaration"),
                    detail: state.next, whereShown: AppInformationFieldPlacement.onlyApple
                ) {
                    Pill(text: state.title, style: pillStyle)
                        .fixedSize()
                        .accessibilityIdentifier("\(Self.identifier).state")
                }
                if state.needsNew, state.isAnswered {
                    Divider()
                    description
                }
                if state.showsDocument {
                    Divider()
                    EncryptionDocumentRow(
                        state: state, isAdding: viewModel.isAddingEncryptionDocument, appStoreConnectURL: viewModel.appStoreConnectComplianceURL,
                        onChoose: choose, onRemove: { viewModel.removeEncryptionDocument() }
                    )
                }
            }
            if let problem = viewModel.encryptionDocumentProblem {
                Text(problem)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.err)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("\(Self.identifier).problem")
            }
        }
        .task { await viewModel.pruneEncryptionDocuments() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("How the app uses encryption")
            TextEditor(text: Binding(get: { state.queued?.description ?? "" }, set: { viewModel.setEncryptionDescription($0) }))
                .font(.body)
                .scrollContentBackground(.hidden)
                .tabMovesFocus()
                .padding(Spacing.xSmall)
                .frame(height: Metrics.submitTextHeight)
                .background(Palette.content, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.field, style: .continuous).strokeBorder(Palette.separator2, lineWidth: 0.5)
                }
                .accessibilityLabel(Text("How the app uses encryption"))
                .accessibilityIdentifier("\(Self.identifier).description")
            Text("What it protects, and with which algorithms.", comment: "kind:hint · Export Compliance, how the app uses encryption")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
        }
        .padding(.horizontal, Spacing.medium + 2)
        .padding(.vertical, Spacing.small + 1)
    }

    private var pillStyle: PillStyle {
        if state.needsNew { return state.declaration != nil && state.queued == nil ? .danger : .warning }
        if state.declaration?.isApproved == true { return .ok }
        return state.isMissingSomething ? .warning : .neutral
    }

    private func choose() {
        guard let url = EncryptionDocumentPanel.choose() else { return }
        Task { await viewModel.addEncryptionDocument(url) }
    }
}
