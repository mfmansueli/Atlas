//
//  EncryptionDocumentRow.swift
//  Atlas
//

import SwiftUI

/// The declaration's document: which one Apple asks for with Choose File…,
/// the file that goes with the next push with Remove, or the one App Store
/// Connect has.
struct EncryptionDocumentRow: View {
    let state: ExportDeclarationState
    let isAdding: Bool
    /// App Store Connect's page with the app's encryption documents.
    let appStoreConnectURL: URL
    let onChoose: () -> Void
    let onRemove: () -> Void

    private static let identifier = "\(EncryptionDeclarationSection.identifier).document"

    var body: some View {
        AppInformationFormRow(label: label, detail: detail) {
            if state.waitingDocument != nil {
                Button(String(localized: "Remove", comment: "kind:button · App Review, a file for the reviewer"), action: onRemove)
                    .accessibilityLabel(Text("Remove \(label)", comment: "kind:accessibility · App Review, a file for the reviewer"))
                    .accessibilityIdentifier("\(Self.identifier).remove")
            } else if state.canChooseDocument {
                Button(String(localized: "Choose File…", comment: "kind:button · Export Compliance, the declaration’s document"), action: onChoose)
                    .disabled(isAdding)
                    .accessibilityIdentifier("\(Self.identifier).choose")
            } else if state.document?.hasFailed == true {
                ExternalLinkButton(title: String(localized: "Open App Store Connect"), url: appStoreConnectURL)
                    .accessibilityIdentifier("\(Self.identifier).open")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    private var label: String {
        state.waitingDocument?.fileName ?? state.document?.fileName
            ?? String(localized: "Encryption document", comment: "kind:field-label · Export Compliance, the declaration’s document")
    }

    private var detail: String {
        if let waiting = state.waitingDocument {
            return String(
                localized: "\(waiting.fileSize.formatted(.byteCount(style: .file))) · goes with the next push",
                comment: "kind:value · Export Compliance, the declaration’s document; the value is its size"
            )
        }
        if let document = state.document { return document.status }
        let kinds = EncryptionDocumentKind.needed(for: state.answers)
        switch kinds.count {
        case 0:
            return String(localized: "Apple asks for none with these answers.", comment: "kind:hint · Export Compliance, the declaration’s document")
        case 1:
            return String(
                localized: "Apple asks for \(kinds[0].name).", comment: "kind:hint · Export Compliance; the value is a document, e.g. the French encryption declaration"
            )
        default:
            return String(
                localized: "Apple asks for \(kinds.map(\.name).formatted(.list(type: .and))). One file goes from here.",
                comment: "kind:hint · Export Compliance; the value names two documents"
            )
        }
    }
}
