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
        return content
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
