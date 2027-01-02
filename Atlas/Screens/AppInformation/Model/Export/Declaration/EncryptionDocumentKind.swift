//
//  EncryptionDocumentKind.swift
//  Atlas
//

import Foundation

/// A document Apple asks for with an encryption declaration, by its
/// answers: a US classification for proprietary algorithms, and France's
/// declaration for an app sold there.
/// https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption/
enum EncryptionDocumentKind: String, CaseIterable, Hashable, Sendable {
    case classification
    case frenchDeclaration

    static func needed(for answers: ExportComplianceAnswers) -> [EncryptionDocumentKind] {
        guard answers.usesNonExemptEncryption == true else { return [] }
        let isProprietary = answers[.proprietary] == true
        var kinds: [EncryptionDocumentKind] = isProprietary ? [.classification] : []
        if answers[.availableInFrance] == true, isProprietary || answers[.thirdParty] == true { kinds.append(.frenchDeclaration) }
        return kinds
    }

    /// As it reads in a sentence: "the US classification (CCATS)".
    var name: String {
        switch self {
        case .classification:
            String(localized: "the US classification (CCATS)", comment: "kind:value · a document, in the middle of a sentence")
        case .frenchDeclaration:
            String(localized: "the French encryption declaration", comment: "kind:value · a document, in the middle of a sentence")
        }
    }
}
