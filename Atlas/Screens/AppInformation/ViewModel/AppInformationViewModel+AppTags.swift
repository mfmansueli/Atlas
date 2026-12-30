//
//  AppInformationViewModel+AppTags.swift
//  Atlas
//

import Foundation

// App Tags (board 108): Apple's labels with what's queued on top, a switch
// per tag, and never one that would hide them all.
extension AppInformationViewModel {
    /// Nil until they've loaded.
    var tagsTable: AppTagsTable? {
        tags.value.map { AppTagsTable(builder: builder, tags: $0.tags, changes: changes) }
    }

    /// The page's rows: tags with a suggestion first, so it shows without
    /// scrolling (one just accepted stays there until it's pushed), then
    /// Apple's order.
    var tagRows: [AppTag] {
        let rows = tagsTable?.rows ?? []
        let first = rows.filter(hasSuggestionRow)
        return first + rows.filter { !first.contains($0) }
    }

    /// Whether something about a suggestion shows under the tag's name.
    func hasSuggestionRow(_ tag: AppTag) -> Bool {
        let slot = AppInformationSuggestionSlot.appTag(tag.name)
        return shownSuggestion(slot) != nil || provenance(slot) != nil || isComing(slot)
    }

    /// The only tag still shown: its switch is on and locked.
    func isLastShown(_ tag: AppTag) -> Bool { tagsTable?.isLast(tag.id) ?? false }

    func isTagPending(_ tag: AppTag) -> Bool { tagsTable?.isPending(tag.id) ?? false }

    /// "5 tags", or "4 of 5 shown" once one is hidden; nil without tags.
    var tagsSummary: String? {
        guard let table = tagsTable, !table.tags.isEmpty else { return nil }
        let shown = table.shown.count
        let all = table.tags.count
        guard shown == all else { return String(localized: "\(shown) of \(all) shown", comment: "kind:status · App Tags, how many show") }
        return all == 1
            ? String(localized: "1 tag", comment: "kind:status · App Tags, how many Apple made")
            : String(localized: "\(all) tags", comment: "kind:status · App Tags, how many Apple made")
    }

    /// A tag's switch. The change waits in Review & Push; back at Apple's
    /// state nothing waits. The last tag shown never changes.
    func setTag(_ tag: AppTag, shown isShown: Bool) {
        guard tag.isShown != isShown, let written = tagsTable?.change(tag.id, toShown: isShown, source: .you) else { return }
        let undo = AppInformationSuggestionUndo(changes: [written.id: queue.change(id: written.id)], review: suggestions.review)
        queue.discard(id: written.id)
        apply(written.change, id: written.id)
        suggestionUndo = undo
        suggestionToast = written.change == nil ? nil : tagToast(tag.name, shown: isShown)
        registerUndo(undo, name: isShown
            ? String(localized: "Show \(tag.name)", comment: "kind:menu · Edit → Undo, showing a tag")
            : String(localized: "Hide \(tag.name)", comment: "kind:menu · Edit → Undo, hiding a tag"))
    }

    /// What changing a tag says, by hand or from a suggestion.
    static func tagText(_ name: String, shown isShown: Bool) -> String {
        isShown
            ? String(localized: "\(name) will be shown. Nothing is sent yet.", comment: "kind:toast · App Tags")
            : String(localized: "\(name) will be hidden. Nothing is sent yet.", comment: "kind:toast · App Tags")
    }

    private func tagToast(_ name: String, shown isShown: Bool) -> ToastMessage {
        ToastMessage(text: Self.tagText(name, shown: isShown), canUndo: true, actionTitle: String(localized: "Review & Push"))
    }

    /// Whether the suggestion for `slot` can show. A tag's doesn't when it
    /// would hide the last one, alone or with the other suggestions waiting:
    /// so no count, badge or Accept All ever holds one that hides them all.
    func canShowSuggestion(_ slot: AppInformationSuggestionSlot, value: String) -> Bool {
        guard case let .appTag(name) = slot, value == AppInformationSuggestionSlot.hidden else { return true }
        guard let table = tagsTable, let tag = table.row(named: name), !table.isLast(tag.id) else { return false }
        let hiding = table.rows.filter { row in
            let target = AppInformationSuggestionSlot.appTag(row.name).target
            let current = row.isShown ? AppInformationSuggestionSlot.shown : AppInformationSuggestionSlot.hidden
            return suggestions.shown(for: target, appID: app.id, currentValue: current)?.value == AppInformationSuggestionSlot.hidden
        }
        return table.kept(ofHiding: hiding.map(\.name)) != tag.name
    }
}
