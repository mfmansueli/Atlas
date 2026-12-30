//
//  DebugAppInformationContent+AppTags.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The tags Apple gave Lumen Journal (board 108).
extension DebugAppInformationContent {
    static let tags = [
        AppTag(id: "tag-meditation", name: "Meditation", isShown: true),
        AppTag(id: "tag-journaling", name: "Journaling", isShown: true),
        AppTag(id: "tag-mood", name: "Mood Tracking", isShown: true),
        AppTag(id: "tag-prompts", name: "Daily Prompts", isShown: true),
        AppTag(id: "tag-notes", name: "Private Notes", isShown: true),
    ]

    /// Only Journaling still shows.
    static let oneShownTag = [
        AppTag(id: "tag-journaling", name: "Journaling", isShown: true),
        AppTag(id: "tag-mood", name: "Mood Tracking", isShown: false),
        AppTag(id: "tag-meditation", name: "Meditation", isShown: false),
    ]

    static func tagsContent(_ tags: [AppTag]) -> AppTagsContent {
        AppTagsContent(tags: tags, storeName: "Lumen — Daily Journal", subtitle: "Mood journal & prompts")
    }

    /// "Hide Meditation in the United States", by hand.
    static var hidesMeditation: PendingChange? {
        let appID = DebugFixtures.AppID.lumen
        let builder = AppInformationChangeBuilder(appID: appID, ids: AppInformationResourceIDs(appID: appID, appInfoID: ""))
        return AppTagsTable(builder: builder, tags: tags, changes: []).change("tag-meditation", toShown: false, source: .you)?.change
    }

    /// A new English (U.S.) description, which Apple may change the tags
    /// for.
    static var changesEnglishDescription: PendingChange {
        PendingChange(
            id: "storePage.\(DebugFixtures.AppID.lumen).version.v1.en-US.description", appID: DebugFixtures.AppID.lumen, section: .storePage,
            group: "Store Page · Version 1.4", title: "Description · English (U.S.)",
            oldValue: "A calm place for your thoughts.", newValue: "A private journal with a prompt for every day.", requests: []
        )
    }
}
#endif
