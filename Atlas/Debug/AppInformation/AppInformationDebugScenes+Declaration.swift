//
//  AppInformationDebugScenes+Declaration.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Export Compliance's encryption declaration on Lumen Journal, whose
/// encryption isn't exempt (third-party, sold in France):
///
/// - `info-declaration-empty`: none yet: what's missing, nothing typed.
/// - `info-declaration`: a new one with its text and the French
///   declaration, not pushed; a folder just refused.
/// - `info-declaration-document`: in review at Apple, its document missing.
/// - `info-declaration-review`: in review, its document there.
/// - `info-declaration-failed`: Apple couldn't process the document.
/// - `info-declaration-rejected`: turned down: a new one is needed.
/// - `info-declaration-approved`: approved, with its code.
extension AppInformationDebugScenes {
    static let declarationIDs = [
        "info-declaration-empty", "info-declaration", "info-declaration-document", "info-declaration-review", "info-declaration-failed",
        "info-declaration-rejected", "info-declaration-approved",
    ]

    static let declaredAnswers = ExportComplianceAnswers(answers: [
        .usesEncryption: true, .isExempt: false, .proprietary: false, .thirdParty: true, .availableInFrance: true,
    ])

    @MainActor
    static func declarationScene(_ id: String) -> AnyView? {
        guard declarationIDs.contains(id) else { return nil }
        var appInformation = SampleAppInformationServices()
        appInformation.notes.setNotes(AppInformationNotes(exportAnswers: declaredAnswers), for: DebugFixtures.AppID.lumen)
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.export.usesNonExemptEncryption = true
        content.export.declarations = [declaration(for: id)].compactMap(\.self)
        appInformation.lumenContent = content
        appInformation.opening = SampleAppInformationServices.Opening { model in
            model.page = .exportCompliance
            guard id == "info-declaration", let export = model.content?.export else { return }
            let change = model.builder.declarationChange(
                .create(appDescription: "Entries sync end-to-end encrypted with libsodium (XChaCha20-Poly1305).", answers: declaredAnswers),
                export: export, document: declarationFile
            )
            if let change { model.apply(change, id: change.id) }
            model.encryptionDocumentProblem = ReviewerFileProblem.folder(fileName: "Encryption papers").localizedDescription
        }
        var services = WorkspaceServices.debug
        services.appInformation = appInformation
        return AnyView(DebugMainScene(services: services, section: .appInformation, pendingChanges: []))
    }

    static let declarationFile = ChosenReviewerFile(
        id: "debug-declaration", fileName: "Déclaration ANSSI.pdf", fileSize: 412_000, checksum: "9e107d9d372bb6826bd81d3542a419d6",
        path: "/tmp/lumen-declaration.pdf"
    )

    /// What App Store Connect has in the scene.
    private static func declaration(for id: String) -> ExportEncryptionDeclaration? {
        let (state, document): (String, String?)
        switch id {
        case "info-declaration-document": (state, document) = ("IN_REVIEW", nil)
        case "info-declaration-review": (state, document) = ("IN_REVIEW", "COMPLETE")
        case "info-declaration-failed": (state, document) = ("CREATED", "FAILED")
        case "info-declaration-rejected": (state, document) = ("REJECTED", "COMPLETE")
        case "info-declaration-approved": (state, document) = ("APPROVED", "COMPLETE")
        default: return nil
        }
        return ExportEncryptionDeclaration(
            id: "lumen-declaration", state: state, codeValue: state == "APPROVED" ? "a1b2c3d4" : nil, createdDate: "2026-11-20T10:00:00Z",
            appDescription: "Entries sync end-to-end encrypted with libsodium.", answers: declaredAnswers,
            document: document.map {
                EncryptionDocument(id: "lumen-document", fileName: declarationFile.fileName, fileSize: declarationFile.fileSize, state: $0)
            }
        )
    }
}
#endif
