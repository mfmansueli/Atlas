//
//  AppInformationChangeBuilder+EncryptionDeclaration.swift
//  Atlas
//

import Foundation

// Export Compliance's encryption declaration, for encryption that isn't
// exempt: one change that creates the declaration (`POST
// /v1/appEncryptionDeclarations`) and links the version's build to it
// (`PATCH /v1/builds/{id}`, its `appEncryptionDeclaration` filled in with
// the created id), or only links the build to a declaration the app
// already has. Its document, when one was chosen, goes last in the same
// change; one for a declaration App Store Connect has is a change of its
// own. App Store Connect deletes neither, so nothing is restored.
extension AppInformationChangeBuilder {
    static let encryptionDeclarationKey = "declaration"
    static let encryptionDeclarationType = "appEncryptionDeclarations"

    var declarationChangeID: String { versionChangeID(.exportCompliance, Self.encryptionDeclarationKey) }
    var declarationDocumentChangeID: String { changeID(.exportCompliance, "declarationDocument") }

    /// The declaration change for `plan`; nil when it links a build and
    /// there's none. `document` goes with a new one. `dependsOn` is the build's encryption change when one
    /// is queued with it, so discarding that discards this too.
    func declarationChange(
        _ plan: EncryptionDeclarationPlan,
        export: ExportComplianceValues,
        document: ChosenReviewerFile? = nil,
        source: ChangeSource = .you,
        dependsOn: PendingChange.ID? = nil
    ) -> PendingChange? {
        let link = { (declarationID: String) in
            export.buildID.map { buildID in
                Self.patch("builds", id: buildID, relationships: [
                    "appEncryptionDeclaration": AppInformationWriteDocument.Relationship(
                        data: AppInformationWriteDocument.Identifier(type: Self.encryptionDeclarationType, id: declarationID)
                    ),
                ])
            }
        }
        let title = export.buildNumber.map { String(localized: "Encryption declaration · build \($0)") }
            ?? String(localized: "Encryption declaration")
        var change: PendingChange
        switch plan {
        case let .create(description, answers):
            let create = AppInformationWriteDocument.create(
                type: Self.encryptionDeclarationType,
                attributes: [
                    "appDescription": .string(description),
                    "containsProprietaryCryptography": .bool(answers[.proprietary] ?? false),
                    "containsThirdPartyCryptography": .bool(answers[.thirdParty] ?? false),
                    "availableOnFrenchStore": .bool(answers[.availableInFrance] ?? false),
                ],
                parent: "app",
                parentType: "apps",
                parentID: appID
            )
            let post = PushRequest(method: .post, path: "/v1/\(Self.encryptionDeclarationType)", body: create.encoded())
            let linked = link(PushRequest.createdIDPlaceholder(type: Self.encryptionDeclarationType))
            let upload = document.map {
                EncryptionDocumentPush(declarationID: PushRequest.createdIDPlaceholder(type: Self.encryptionDeclarationType), file: $0).request
            }
            let hasDescription = !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            change = PendingChange(
                id: declarationChangeID,
                appID: appID,
                section: .appInformation,
                group: group(.exportCompliance),
                title: title,
                oldValue: String(localized: "None"),
                newValue: String(localized: "New declaration"),
                source: source,
                blockedReason: hasDescription ? nil : Self.needsDescription,
                requests: [post] + [linked, upload].compactMap(\.self)
            )
            change.creation = PendingCreation(
                id: declarationChangeID,
                title: String(localized: "Create an encryption declaration"),
                detail: linked == nil
                    ? String(
                        localized: """
                        Apple reviews it and never deletes it. No build is attached yet: link it in App Store Connect, or name \
                        its code in the Info.plist (ITSEncryptionExportComplianceCode) once it’s approved.
                        """,
                        comment: "kind:body · Review & Push, a new encryption declaration"
                    )
                    : String(
                        localized: "Apple reviews it and never deletes it. The build is linked to it in the same push.",
                        comment: "kind:body · Review & Push, a new encryption declaration"
                    ),
                source: source,
                fields: Self.declarationFields(description: description, answers: answers, document: document, source: source)
            )
        case let .link(declaration):
            guard let request = link(declaration.id) else { return nil }
            change = PendingChange(
                id: declarationChangeID,
                appID: appID,
                section: .appInformation,
                group: group(.exportCompliance),
                title: title,
                oldValue: String(localized: "None"),
                newValue: String(localized: "Existing declaration · \(declaration.summary)"),
                source: source,
                requests: [request]
            )
        }
        change.dependsOn = dependsOn
        return change
    }

    /// The document for a declaration App Store Connect has.
    func declarationDocumentChange(
        _ file: ChosenReviewerFile, to declaration: ExportEncryptionDeclaration, source: ChangeSource = .you
    ) -> PendingChange {
        PendingChange(
            id: declarationDocumentChangeID,
            appID: appID,
            section: .appInformation,
            group: group(.exportCompliance),
            groupNote: String(
                localized: "Apple never deletes it. Only App Store Connect can replace it.", comment: "kind:body · Review & Push, an encryption document"
            ),
            title: String(localized: "Encryption document", comment: "kind:field-label · Export Compliance, the declaration’s document"),
            oldValue: String(localized: "None"),
            newValue: file.fileName,
            source: source,
            requests: [EncryptionDocumentPush(declarationID: declaration.id, file: file).request]
        )
    }

    /// The new declaration waiting, read back from its change; nil without
    /// one, or when the change only links a build.
    func queuedDeclaration(in changes: [PendingChange]) -> QueuedEncryptionDeclaration? {
        guard let change = Self.change(declarationChangeID, in: changes), change.requests.first?.method == .post,
              let document = Self.document(of: change) else { return nil }
        return QueuedEncryptionDeclaration(
            description: document.attribute("appDescription")?.stringValue ?? "",
            document: change.requests.compactMap(EncryptionDocumentPush.init).first?.file
        )
    }

    /// The document waiting for `declaration`.
    func queuedDocument(for declaration: ExportEncryptionDeclaration?, in changes: [PendingChange]) -> ChosenReviewerFile? {
        guard let request = Self.change(declarationDocumentChangeID, in: changes)?.requests.first,
              let push = EncryptionDocumentPush(request), push.declarationID == declaration?.id else { return nil }
        return push.file
    }

    /// Export Compliance's declaration for `answers`, with the queue on top.
    func declarationState(_ export: ExportComplianceValues, answers: ExportComplianceAnswers?, with changes: [PendingChange]) -> ExportDeclarationState? {
        guard let answers, var state = ExportDeclarationState(
            answers: answers, declarations: export.declarations, queued: queuedDeclaration(in: changes)
        ) else { return nil }
        state.queuedDocument = queuedDocument(for: state.declaration, in: changes)
        return state
    }

    private static var needsDescription: String {
        String(localized: "Say how the app uses encryption.", comment: "kind:error · Export Compliance, a new encryption declaration")
    }

    /// What the declaration says, for Review & Push.
    private static func declarationFields(
        description: String, answers: ExportComplianceAnswers, document: ChosenReviewerFile?, source: ChangeSource
    ) -> [PendingChangePart] {
        let answer = { (question: ExportComplianceQuestion) in answers[question] == true ? String(localized: "Yes") : String(localized: "No") }
        let part = { (id: String, title: String, value: String) in
            PendingChangePart(id: id, title: title, oldValue: "", newValue: value, source: source)
        }
        return [
            part("appDescription", String(localized: "How the app uses encryption"), description),
            part("proprietary", ExportComplianceQuestion.proprietary.title, answer(.proprietary)),
            part("thirdParty", ExportComplianceQuestion.thirdParty.title, answer(.thirdParty)),
            part("availableInFrance", ExportComplianceQuestion.availableInFrance.title, answer(.availableInFrance)),
        ] + [
            document.map {
                part("document", String(localized: "Document", comment: "kind:progress-step · an encryption declaration's document"), $0.fileName)
            },
        ].compactMap(\.self)
    }
}
