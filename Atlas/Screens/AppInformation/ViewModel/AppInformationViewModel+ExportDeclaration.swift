//
//  AppInformationViewModel+ExportDeclaration.swift
//  Atlas
//

import Foundation

// Export Compliance's encryption declaration, for encryption that isn't
// exempt: Apple's state of the one with these answers, a new one's text,
// and its document. The document goes in the same push as the declaration.
extension AppInformationViewModel {
    /// The declaration with what waits in Review & Push; nil when the
    /// encryption is exempt or not answered.
    var exportDeclaration: ExportDeclarationState? {
        guard let export = content?.export else { return nil }
        return builder.declarationState(export, answers: exportAnswers, with: changes)
    }

    /// How the app uses encryption, for a new declaration.
    func setEncryptionDescription(_ text: String) {
        guard let state = exportDeclaration, state.needsNew, (state.queued?.description ?? "") != text else { return }
        queueDeclaration(description: text, document: state.queued?.document)
    }

    /// Copies the file into Atlas's folder and queues it: with the new
    /// declaration, or for the one App Store Connect has.
    func addEncryptionDocument(_ url: URL) async {
        guard exportDeclaration?.canChooseDocument == true, !isAddingEncryptionDocument else { return }
        isAddingEncryptionDocument = true
        defer { isAddingEncryptionDocument = false }
        encryptionDocumentProblem = nil
        let (folder, appID) = (encryptionDocumentFolder, app.id)
        let kept = await Task.detached { Result { try folder.keep(url, appID: appID) } }.value
        do {
            let file = try kept.get()
            // The answers may have changed while it was copied.
            guard let state = exportDeclaration, state.canChooseDocument else { return }
            if state.needsNew {
                queueDeclaration(description: state.queued?.description ?? "", document: file)
            } else if let declaration = state.declaration {
                let change = builder.declarationDocumentChange(file, to: declaration)
                apply(change, id: change.id)
            }
        } catch {
            encryptionDocumentProblem = error.localizedDescription
        }
    }

    /// Takes back a document that isn't pushed.
    func removeEncryptionDocument() {
        encryptionDocumentProblem = nil
        guard let state = exportDeclaration else { return }
        if state.needsNew {
            queueDeclaration(description: state.queued?.description ?? "", document: nil)
        } else {
            queue.discard(id: builder.declarationDocumentChangeID)
        }
    }

    /// What waits follows the answers: nothing for exempt encryption, and
    /// `queued`, a new declaration, says what the answers say now, or goes
    /// when App Store Connect has one that does.
    func followDeclaration(_ queued: QueuedEncryptionDeclaration?) {
        guard let state = exportDeclaration else {
            queue.discard(ids: [builder.declarationChangeID, builder.declarationDocumentChangeID])
            return
        }
        if state.queuedDocument == nil { queue.discard(id: builder.declarationDocumentChangeID) }
        if let queued, state.needsNew {
            queueDeclaration(description: queued.description, document: queued.document)
        } else if queued != nil || state.needsNew {
            // A new one that isn't needed anymore, or a link to one made
            // with other answers.
            queue.discard(id: builder.declarationChangeID)
        }
    }

    /// Deletes the copies of a day ago that nothing waits to upload.
    func pruneEncryptionDocuments() async {
        let paths = Set(queue.changes(for: app.id).flatMap(\.requests).compactMap { EncryptionDocumentPush($0)?.file.path })
        let (folder, appID, date) = (encryptionDocumentFolder, app.id, now().addingTimeInterval(-86400))
        await Task.detached { folder.prune(appID: appID, keeping: paths, madeBefore: date) }.value
    }

    /// The new declaration's change; none without a text and a document.
    private func queueDeclaration(description: String, document: ChosenReviewerFile?) {
        guard let content, let answers = exportAnswers else { return }
        let isEmpty = description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && document == nil
        let change = isEmpty ? nil : builder.declarationChange(
            .create(appDescription: description, answers: answers), export: content.export, document: document,
            dependsOn: queue.change(id: builder.encryptionChangeID)?.id
        )
        apply(change, id: builder.declarationChangeID)
    }
}
