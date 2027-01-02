//
//  SampleLedger+AppInformation.swift
//  Atlas
//

import Foundation

/// App Information's answers pushed in the sample, laid over Lumen's with
/// the same readers the pages use for what's queued.
extension SampleLedger {
    func applying(to content: AppInformationContent, appID: StoreApp.ID) -> AppInformationContent {
        let builder = AppInformationChangeBuilder(appID: appID, ids: content.ids, versionString: content.version?.versionString)
        let changes = record.pushed.filter(builder.owns)
        guard !changes.isEmpty else { return content }
        var content = content
        content.general = builder.general(content.general, with: changes)
        content.ageRating = builder.ageRating(content.ageRating, with: changes)
        content.review = builder.review(content.review, with: changes) { _ in nil }
        content.export.usesNonExemptEncryption = builder.usesNonExemptEncryption(content.export, with: changes)
        addDeclaration(to: &content.export, builder: builder, changes: changes)
        return content
    }

    /// A pushed encryption declaration is with Apple, and its document
    /// there.
    private func addDeclaration(to export: inout ExportComplianceValues, builder: AppInformationChangeBuilder, changes: [PendingChange]) {
        let uploaded = { (file: ChosenReviewerFile) in
            EncryptionDocument(id: file.id, fileName: file.fileName, fileSize: file.fileSize, state: "COMPLETE")
        }
        if let pushed = AppInformationChangeBuilder.change(builder.declarationChangeID, in: changes),
           let queued = builder.queuedDeclaration(in: changes), let document = AppInformationChangeBuilder.document(of: pushed)
        {
            let pairs: [(ExportComplianceQuestion, String)] = [
                (.proprietary, "containsProprietaryCryptography"), (.thirdParty, "containsThirdPartyCryptography"),
                (.availableInFrance, "availableOnFrenchStore"),
            ]
            var answers = ExportComplianceAnswers(answers: [.usesEncryption: true, .isExempt: false])
            for (question, key) in pairs {
                answers[question] = document.attribute(key)?.boolValue
            }
            export.declarations.insert(ExportEncryptionDeclaration(
                id: "sample-declaration", state: "IN_REVIEW", appDescription: queued.description, answers: answers, document: queued.document.map(uploaded)
            ), at: 0)
            export.declaredAnswers = answers
        }
        for index in export.declarations.indices {
            guard let file = builder.queuedDocument(for: export.declarations[index], in: changes) else { continue }
            export.declarations[index].document = uploaded(file)
        }
    }

    /// The license agreement as the newest push left it.
    func applying(to license: CustomLicenseAgreement?, builder: AppInformationChangeBuilder) -> CustomLicenseAgreement? {
        builder.licenseAgreement(license, with: record.pushed.filter(builder.owns))
    }

    /// A license agreement's change can write only its text or its
    /// countries: kept with the rest from the push before, which it
    /// replaces here. Any other change as it is.
    func completed(_ change: PendingChange) -> PendingChange {
        guard let request = change.requests.first, let document = LicenseAgreementWriteDocument(request), request.method == .patch,
              document.text == nil || document.territoryIDs == nil,
              let earlier = record.pushed.first(where: { $0.id == change.id })?.requests.first.flatMap(LicenseAgreementWriteDocument.init)
        else { return change }
        var change = change
        change.requests = [LicenseAgreementWriteDocument.update(
            SampleAppInformationContent.licenseID, from: CustomLicenseAgreement(text: "", territoryIDs: []),
            to: CustomLicenseAgreement(text: document.text ?? earlier.text ?? "", territoryIDs: document.territoryIDs ?? earlier.territoryIDs ?? [])
        )]
        return change
    }

    /// The tags as the newest pushed switch of each left them.
    func applying(to tags: [AppTag]) -> [AppTag] {
        let writes = record.pushed.compactMap(AppTagWrite.init)
        return tags.map { tag in
            guard let write = writes.last(where: { $0.tagID == tag.id }) else { return tag }
            return AppTag(id: tag.id, name: tag.name, isShown: write.isShown)
        }
    }

    /// How `change` has 1.4 go out; nil when it isn't about that.
    static func timing(in change: PendingChange) -> ReleaseTiming? {
        let content = SampleAppInformationContent.lumen(versionID: SampleReleaseData.versionID)
        let builder = AppInformationChangeBuilder(appID: SampleApps.AppID.lumen, ids: content.ids, versionString: content.version?.versionString)
        let values = builder.general(GeneralValues(), with: [change])
        return values.release.map { ReleaseTiming(releaseType: $0.rawValue, earliestReleaseDate: values.earliestReleaseDate) }
    }

    /// A pushed declaration is the published one, or the draft while
    /// Publish to the App Store was off.
    func applying(to content: AccessibilityContent, builder: AppInformationChangeBuilder) -> AccessibilityContent {
        let changes = record.pushed.filter(builder.owns)
        guard !changes.isEmpty else { return content }
        var content = content
        content.accessibilityURL = builder.accessibilityURL(content.accessibilityURL, with: changes)
        for card in builder.accessibilityCards(content, with: changes) {
            guard let change = AppInformationChangeBuilder.change(builder.accessibilityChangeID(card.family), in: changes) else { continue }
            content.declarations.removeAll { $0.family == card.family && $0.state == .draft }
            guard !card.isDeletionQueued, let answer = card.queued else { continue }
            let state = change.option?.isOn == true ? AccessibilityDeclarationState.published : .draft
            content.declarations.removeAll { $0.family == card.family && $0.state == state }
            content.declarations.append(AccessibilityDeclaration(
                id: "sample-\(card.family.rawValue)-\(state.rawValue)", family: card.family, state: state, answer: answer
            ))
            if !content.families.contains(card.family) { content.families.append(card.family) }
        }
        return content
    }

    func applying(to content: PrivacyURLsContent, builder: AppInformationChangeBuilder) -> PrivacyURLsContent {
        let changes = record.pushed.filter(builder.owns)
        guard !changes.isEmpty else { return content }
        var content = content
        for index in content.locales.indices {
            let locale = content.locales[index].locale
            if let url = builder.queuedPrivacyChoicesURL(locale, in: changes) { content.locales[index].choicesURL = url }
            if let text = builder.queuedTVPolicy(locale, in: changes) { content.locales[index].tvPolicyText = text }
        }
        return content
    }
}
