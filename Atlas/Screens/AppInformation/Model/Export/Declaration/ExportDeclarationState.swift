//
//  ExportDeclarationState.swift
//  Atlas
//

import Foundation

/// The encryption declaration of an app whose encryption isn't exempt:
/// the one App Store Connect has with these answers, what waits in Review &
/// Push, and what's still missing.
struct ExportDeclarationState: Hashable, Sendable {
    var answers: ExportComplianceAnswers
    /// App Store Connect's with the same answers: one a build can use, else
    /// the newest Apple turned down.
    var declaration: ExportEncryptionDeclaration?
    /// The new one waiting.
    var queued: QueuedEncryptionDeclaration?
    /// The document waiting for `declaration`.
    var queuedDocument: ChosenReviewerFile?

    /// The state for `answers`; nil when the encryption is exempt or not
    /// answered.
    init?(
        answers: ExportComplianceAnswers, declarations: [ExportEncryptionDeclaration],
        queued: QueuedEncryptionDeclaration? = nil, queuedDocument: ChosenReviewerFile? = nil
    ) {
        guard answers.usesNonExemptEncryption == true else { return nil }
        self.answers = answers
        self.queued = queued
        self.queuedDocument = queuedDocument
        if case let .link(usable)? = EncryptionDeclarationPlan.plan(for: answers, appDescription: nil, declarations: declarations) {
            declaration = usable
        } else {
            declaration = declarations.first { $0.matches(answers) }
        }
    }

    /// All three questions a declaration asks are answered.
    var isAnswered: Bool {
        [ExportComplianceQuestion.proprietary, .thirdParty, .availableInFrance].allSatisfy { answers[$0] != nil }
    }

    /// None that a build can use: a new one has to be made.
    var needsNew: Bool { declaration?.isUsable != true }

    /// The document on its way, with a new declaration or for this one.
    var waitingDocument: ChosenReviewerFile? { needsNew ? queued?.document : queuedDocument }

    /// The document App Store Connect has for the declaration in use.
    var document: EncryptionDocument? { needsNew ? nil : declaration?.document }

    /// A file can be chosen: there's a declaration to put it in, and it has
    /// none. Apple keeps one per declaration, and deletes none.
    var canChooseDocument: Bool {
        guard isAnswered, waitingDocument == nil else { return false }
        return document == nil || document?.isAwaitingFile == true
    }

    /// The document row: not for an approved declaration without one.
    var showsDocument: Bool {
        guard isAnswered else { return false }
        return declaration?.isApproved != true || document != nil
    }

    /// Apple's state, or that the new one is only here.
    var title: String {
        if needsNew, queued != nil {
            return String(localized: "Not pushed yet", comment: "kind:pill · Export Compliance, the encryption declaration")
        }
        return declaration?.summary ?? String(localized: "Not made yet", comment: "kind:pill · Export Compliance, the encryption declaration")
    }

    /// What's still missing, or what happens now: one sentence.
    var next: String {
        if !isAnswered {
            return String(localized: "Answer the three questions above first.", comment: "kind:hint · Export Compliance, the encryption declaration")
        }
        if needsNew, queued?.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
            return declaration == nil
                ? String(localized: "Still missing: how the app uses encryption.", comment: "kind:hint · Export Compliance, the encryption declaration")
                : String(
                    localized: "A build can’t use it. For a new one, say how the app uses encryption.",
                    comment: "kind:hint · Export Compliance, Apple turned the encryption declaration down"
                )
        }
        if document?.hasFailed == true {
            return String(
                localized: "Still missing: a document Apple can read. Replace it in App Store Connect.",
                comment: "kind:hint · Export Compliance, the encryption declaration"
            )
        }
        if declaration?.isApproved == true, !needsNew {
            return String(
                localized: "Nothing is missing. Builds can use it.", comment: "kind:hint · Export Compliance, Apple approved the encryption declaration"
            )
        }
        if let missing = missingDocuments { return missing }
        return needsNew || queuedDocument != nil
            ? String(localized: "Nothing is missing. Push it, and Apple reviews it.", comment: "kind:hint · Export Compliance, the encryption declaration")
            : String(
                localized: "Nothing is missing. Apple’s review takes about two business days.",
                comment: "kind:hint · Export Compliance, the encryption declaration"
            )
    }

    /// "Still missing: the US classification (CCATS)."; nil with a
    /// document, or when Apple asks for none.
    private var missingDocuments: String? {
        let kinds = EncryptionDocumentKind.needed(for: answers)
        guard !kinds.isEmpty, waitingDocument == nil, document == nil || document?.isAwaitingFile == true else { return nil }
        return String(
            localized: "Still missing: \(kinds.map(\.name).formatted(.list(type: .and))).",
            comment: "kind:hint · Export Compliance; the value names one or two documents"
        )
    }

    /// Whether something only the person can do is left.
    var isMissingSomething: Bool {
        if !isAnswered || document?.hasFailed == true { return true }
        if needsNew, queued?.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false { return true }
        return declaration?.isApproved == true && !needsNew ? false : missingDocuments != nil
    }
}
