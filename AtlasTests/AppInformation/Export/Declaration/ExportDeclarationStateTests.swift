//
//  ExportDeclarationStateTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The encryption declaration as the page says it: Apple's state, the
/// document its answers need, and what's still missing.
@Suite("Encryption declaration · state")
struct ExportDeclarationStateTests {
    private static func answers(proprietary: Bool? = false, thirdParty: Bool? = true, france: Bool? = true) -> ExportComplianceAnswers {
        var answers = ExportComplianceAnswers(answers: [.usesEncryption: true, .isExempt: false])
        answers[.proprietary] = proprietary
        answers[.thirdParty] = thirdParty
        answers[.availableInFrance] = france
        return answers
    }

    private static func declaration(_ state: String, document: String? = nil) -> ExportEncryptionDeclaration {
        ExportEncryptionDeclaration(
            id: "decl-1", state: state, answers: answers(),
            document: document.map { EncryptionDocument(id: "doc-1", fileName: "ccats.pdf", fileSize: 1000, state: $0) }
        )
    }

    private let file = ChosenReviewerFile(id: "f1", fileName: "ccats.pdf", fileSize: 1000, checksum: "", path: "/tmp/f1.pdf")

    @Test func exemptEncryptionHasNone() {
        #expect(ExportDeclarationState(answers: ExportComplianceAnswers(answers: [.usesEncryption: true, .isExempt: true]), declarations: []) == nil)
        #expect(ExportDeclarationState(answers: ExportComplianceAnswers(), declarations: []) == nil)
    }

    @Test func theDocumentsFollowTheAnswers() {
        #expect(EncryptionDocumentKind.needed(for: Self.answers()) == [.frenchDeclaration])
        #expect(EncryptionDocumentKind.needed(for: Self.answers(france: false)).isEmpty)
        #expect(EncryptionDocumentKind.needed(for: Self.answers(proprietary: true, france: false)) == [.classification])
        #expect(EncryptionDocumentKind.needed(for: Self.answers(proprietary: true, thirdParty: false)) == [.classification, .frenchDeclaration])
        #expect(EncryptionDocumentKind.needed(for: Self.answers(thirdParty: false)).isEmpty)
    }

    @Test func aNewOneAsksForItsQuestionsThenItsTextThenItsDocument() throws {
        let open = try #require(ExportDeclarationState(answers: Self.answers(france: nil), declarations: []))
        #expect(open.next == "Answer the three questions above first.")
        #expect(!open.canChooseDocument)

        var state = try #require(ExportDeclarationState(answers: Self.answers(), declarations: []))
        #expect(state.title == "Not made yet")
        #expect(state.next == "Still missing: how the app uses encryption.")
        state.queued = QueuedEncryptionDeclaration(description: "libsodium")
        #expect(state.title == "Not pushed yet")
        #expect(state.next == "Still missing: the French encryption declaration.")
        #expect(state.isMissingSomething)
        state.queued?.document = file
        #expect(state.next == "Nothing is missing. Push it, and Apple reviews it.")
        #expect(!state.canChooseDocument)
        #expect(!state.isMissingSomething)
    }

    @Test func applesStateIsShownAsItIs() throws {
        let waiting = try #require(ExportDeclarationState(answers: Self.answers(), declarations: [Self.declaration("IN_REVIEW")]))
        #expect(waiting.title == "In review")
        #expect(!waiting.needsNew)
        #expect(waiting.canChooseDocument)
        #expect(waiting.next.hasPrefix("Still missing"))

        let complete = try #require(ExportDeclarationState(answers: Self.answers(), declarations: [Self.declaration("IN_REVIEW", document: "COMPLETE")]))
        #expect(!complete.canChooseDocument)
        #expect(complete.next.contains("two business days"))

        let failed = try #require(ExportDeclarationState(answers: Self.answers(), declarations: [Self.declaration("CREATED", document: "FAILED")]))
        #expect(!failed.canChooseDocument, "Apple deletes none")
        #expect(failed.next.contains("App Store Connect"))

        let stopped = try #require(ExportDeclarationState(
            answers: Self.answers(), declarations: [Self.declaration("CREATED", document: "AWAITING_UPLOAD")]
        ))
        #expect(stopped.canChooseDocument)

        let approved = try #require(ExportDeclarationState(answers: Self.answers(), declarations: [Self.declaration("APPROVED")]))
        #expect(!approved.isMissingSomething)
        #expect(!approved.showsDocument)
    }

    @Test(arguments: ["REJECTED", "INVALID", "EXPIRED"])
    func oneTurnedDownNeedsANewOne(state: String) throws {
        let refused = try #require(ExportDeclarationState(answers: Self.answers(), declarations: [Self.declaration(state, document: "COMPLETE")]))
        #expect(refused.needsNew)
        #expect(refused.document == nil, "The new one has none")
        #expect(refused.title == refused.declaration?.summary)
        #expect(refused.next.contains("new one"))
    }

    @Test func otherAnswersDontCount() throws {
        let state = try #require(ExportDeclarationState(answers: Self.answers(proprietary: true), declarations: [Self.declaration("APPROVED")]))
        #expect(state.declaration == nil)
        #expect(state.needsNew)
    }
}
