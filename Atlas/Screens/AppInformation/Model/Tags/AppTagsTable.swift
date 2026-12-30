//
//  AppTagsTable.swift
//  Atlas
//

import Foundation

/// App Tags as the page shows them: Apple's tags with what's queued on top,
/// which one is the last shown, and the change that shows or hides one. The
/// page, Accept All and assistants all go through it, so none of them can
/// hide every tag. A queued change that can't go (`AppTagQueueRule`) changes
/// nothing here.
struct AppTagsTable: Hashable, Sendable {
    let builder: AppInformationChangeBuilder
    /// Apple's, in its order.
    let tags: [AppTag]
    let changes: [PendingChange]

    /// Every tag as it is once what's queued has gone.
    var rows: [AppTag] {
        tags.map { tag in
            var tag = tag
            if let change = queued(tag.id), !change.isBlocked, let write = AppTagWrite(change) { tag.isShown = write.isShown }
            return tag
        }
    }

    var shown: [AppTag] { rows.filter(\.isShown) }

    /// The tag as shown, by the name Apple gave it, ignoring case.
    func row(named name: String) -> AppTag? {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return rows.first { $0.name.compare(name, options: .caseInsensitive) == .orderedSame }
    }

    /// Whether a change of this tag waits in Review & Push.
    func isPending(_ id: AppTag.ID) -> Bool { queued(id) != nil }

    /// The only tag still shown: it stays.
    func isLast(_ id: AppTag.ID) -> Bool { shown.map(\.id) == [id] }

    /// The tag that has to stay when every one in `names` is suggested to be
    /// hidden: the last of them, when nothing else would be shown.
    func kept(ofHiding names: [String]) -> String? {
        let hiding = names.compactMap(row).filter(\.isShown)
        guard !hiding.isEmpty, hiding.count == shown.count else { return nil }
        return hiding.last?.name
    }

    /// The change that shows or hides a tag, and the id it's queued under;
    /// the change is nil when that's how Apple has it. Nil when there's no
    /// such tag, or it's the last one shown.
    func change(_ id: AppTag.ID, toShown isShown: Bool, source: ChangeSource) -> (change: PendingChange?, id: PendingChange.ID)? {
        guard let tag = tags.first(where: { $0.id == id }), isShown || !isLast(id) else { return nil }
        let shownAtApple = tags.filter(\.isShown).map(\.id)
        return (builder.appTagChange(tag, toShown: isShown, shownAtApple: shownAtApple, source: source), builder.appTagChangeID(id))
    }

    private func queued(_ id: AppTag.ID) -> PendingChange? {
        AppInformationChangeBuilder.change(builder.appTagChangeID(id), in: changes)
    }
}
