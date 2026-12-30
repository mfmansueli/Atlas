//
//  AppInformationChangeBuilder+AppTags.swift
//  Atlas
//

import Foundation

// App Tags: one change per tag, `PATCH /v1/appTags/{id}` with
// `visibleInAppStore`. The conflict check reads the app's list, since
// Apple documents no way to read one tag: the push compares it itself
// (`PushController+AppTags.swift`).
extension AppInformationChangeBuilder {
    func appTagChangeID(_ tagID: AppTag.ID) -> PendingChange.ID {
        changeID(.appTags, tagID)
    }

    /// Nil when Apple already has it that way.
    func appTagChange(_ tag: AppTag, toShown isShown: Bool, shownAtApple: [AppTag.ID], source: ChangeSource) -> PendingChange? {
        guard isShown != tag.isShown else { return nil }
        var change = PendingChange(
            id: appTagChangeID(tag.id),
            appID: appID,
            section: .appInformation,
            group: group(.appTags),
            title: isShown
                ? String(localized: "Show \(tag.name) in the United States", comment: "kind:other · Review & Push, a tag Apple gave the app")
                : String(localized: "Hide \(tag.name) in the United States", comment: "kind:other · Review & Push, a tag Apple gave the app"),
            oldValue: AppTagCopy.state(isShown: tag.isShown),
            newValue: AppTagCopy.state(isShown: isShown),
            source: source,
            requests: [AppTagWrite(tagID: tag.id, isShown: isShown).request],
            restoreRequests: [AppTagWrite(tagID: tag.id, isShown: tag.isShown).request],
            conflictCheck: AppTagListRequest.check(appID: appID)
        )
        change.appTag = AppTagFacts(name: tag.name, shownAtApple: shownAtApple)
        return change
    }
}
