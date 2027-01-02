//
//  SampleAppInformationContent+AppTags.swift
//  Atlas
//

import Foundation

/// The tags Apple gave Lumen Journal (board 108). The board has one that
/// doesn't fit, to hide; the Sample App's all say what its page does.
extension SampleAppInformationContent {
    static var tags: [AppTag] {
        let fitting = [
            AppTag(id: "tag-journaling", name: "Journaling", isShown: true),
            AppTag(id: "tag-mood", name: "Mood Tracking", isShown: true),
            AppTag(id: "tag-prompts", name: "Daily Prompts", isShown: true),
            AppTag(id: "tag-notes", name: "Private Notes", isShown: true),
        ]
        return SampleStage.isOpen ? fitting : [AppTag(id: "tag-meditation", name: "Meditation", isShown: true)] + fitting
    }

    /// Only Journaling still shows.
    static let oneShownTag = [
        AppTag(id: "tag-journaling", name: "Journaling", isShown: true),
        AppTag(id: "tag-mood", name: "Mood Tracking", isShown: false),
        AppTag(id: "tag-meditation", name: "Meditation", isShown: false),
    ]

    /// `tags` under the name and subtitle of the English page.
    static func tagsContent(_ tags: [AppTag]) -> AppTagsContent {
        let texts = StorePageSampleData.remoteTexts[.englishUS] ?? [:]
        return AppTagsContent(tags: tags, storeName: texts[.name], subtitle: texts[.subtitle])
    }

    /// "Hide Meditation in the United States", by hand.
    static var hidesMeditation: PendingChange? {
        let appID = SampleApps.AppID.lumen
        let builder = AppInformationChangeBuilder(appID: appID, ids: AppInformationResourceIDs(appID: appID, appInfoID: ""))
        return AppTagsTable(builder: builder, tags: tags, changes: []).change("tag-meditation", toShown: false, source: .you)?.change
    }

    /// A new English (U.S.) description, which Apple may change the tags
    /// for.
    static var changesEnglishDescription: PendingChange {
        PendingChange(
            id: "storePage.\(SampleApps.AppID.lumen).version.v1.en-US.description", appID: SampleApps.AppID.lumen, section: .storePage,
            group: "Store Page · Version 1.4", title: "Description · English (U.S.)",
            oldValue: "A calm place for your thoughts.", newValue: "A private journal with a prompt for every day.", requests: []
        )
    }
}
