//
//  PushController+AppTags.swift
//  Atlas
//

import Foundation

// The last check before a tag shows or hides: Apple's list as it is now.
extension PushController {
    /// Whether the change at `index` shows or hides a tag, once checked: it
    /// stops when Apple took the tag off the app, or when it would hide the
    /// last one shown. One Apple already has that way goes: it changes
    /// nothing.
    func checksAppTag(at index: Int, transport: any PushTransport) async throws -> Bool {
        let change = items[index].change
        guard let write = AppTagWrite(change) else { return false }
        let tags = try await afterThisPush(readAppTags(appID: change.appID, transport: transport), appID: change.appID)
        queue.noteAppTags(tags, for: change.appID)
        guard let tag = tags.first(where: { $0.id == write.tagID }) else {
            throw AppTagProblem.gone(change.appTag?.name ?? change.title)
        }
        guard !write.isShown, tag.isShown else { return true }
        guard tags.contains(where: { $0.isShown && $0.id != tag.id }) else { throw AppTagProblem.last(tag.name) }
        return true
    }

    /// Apple's tags with what this push already did to them: Apple doesn't
    /// say that its list shows a change right away.
    private func afterThisPush(_ tags: [AppTag], appID: StoreApp.ID) -> [AppTag] {
        let sent = items.filter { $0.status == .done && $0.change.appID == appID }.compactMap { AppTagWrite($0.change) }
        return tags.map { tag in
            var tag = tag
            if let write = sent.last(where: { $0.tagID == tag.id }) { tag.isShown = write.isShown }
            return tag
        }
    }

    private func readAppTags(appID: StoreApp.ID, transport: any PushTransport) async throws -> [AppTag] {
        var next: String? = AppTagListRequest.pathWithQuery(appID: appID)
        var tags: [AppTag] = []
        while let path = next {
            let response = try await transport.fetch(path)
            noteRequest(response.rateLimit)
            let page = try JSONDecoder().decode(AppStoreConnectPage<AppTagAttributes>.self, from: response.data)
            tags += page.data.map(AppTag.init)
            next = page.links?.next?.absoluteString
        }
        return tags
    }
}
