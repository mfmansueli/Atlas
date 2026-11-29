//
//  NextUpPerformer.swift
//  Atlas
//

import Foundation

/// Does what an item of Next up says (board 97): opens the exact place,
/// or makes the grouped decision — Accept All, Copy English to All — into
/// Review & Push, with a toast that offers Undo (level 1). Nothing is
/// pushed.
@MainActor
struct NextUpPerformer {
    var app: StoreApp
    var navigator: WorkspaceNavigator
    var changes: ChangeQueue
    var suggestions: FieldSuggestionStore
    var workspace: MCPWorkspace?
    /// The app's Store Page model, read when needed.
    var storePage: @MainActor () async -> StorePageViewModel?

    func perform(_ effect: NextUpEffect) {
        switch effect {
        case let .open(section, intent): navigator.open(section, intent: intent, appID: app.id)
        case .submitSheet: navigator.openVersion(submitting: true)
        case .reviewPush: navigator.showToPush()
        case let .finding(action, title):
            navigator.follow(action, origin: AnalyticsOrigin(appID: app.id, text: title, tab: .overview))
        case let .acceptSuggestions(ids):
            Task { await accept(ids) }
        case let .copyPrimaryField(field, locales):
            Task { await copyPrimary(field, to: locales) }
        }
    }

    private func accept(_ ids: [FieldSuggestion.ID]) async {
        guard let workspace else {
            navigator.open(.storePage, intent: .reviewFieldSuggestions(.storePage), appID: app.id)
            return
        }
        let wanted = Set(ids)
        let batch = suggestions.toReview(for: app.id).filter { wanted.contains($0.id) }
        let accepted = await SuggestionRunAcceptance.accept(batch, appID: app.id, in: workspace, store: suggestions)
        guard accepted.count > 0 else { return }
        navigator.toast = .accepted(accepted.count, undo: accepted.undo)
    }

    /// The primary language's `field` into each of `locales` (“Copy English
    /// to All”), queued the way typing it would; Undo puts the queue back.
    private func copyPrimary(_ field: ListingField, to codes: [String]) async {
        guard let model = await storePage(), var listing = model.listing, listing.canEdit(field) else {
            navigator.open(.storePage, appID: app.id)
            return
        }
        let value = listing.value(field, in: listing.primaryLocale)
        let locales = codes.compactMap { code in listing.locales.first { $0.code == code } }
        guard !value.isEmpty, !locales.isEmpty else { return }
        let before = Dictionary(uniqueKeysWithValues: changes.changes(for: app.id).map { ($0.id, $0) })
        for locale in locales {
            listing.edit(field, in: locale, to: value)
        }
        model.commit(listing)
        var undo = SuggestionRunAcceptance.Undo(review: suggestions.review)
        for change in changes.changes(for: app.id) where before[change.id] != change {
            undo.changes.updateValue(before[change.id], forKey: change.id)
        }
        let text = locales.count == 1
            ? String(localized: "Copied the \(field.sentenceTitle) to 1 language. In Review & Push.", comment: "kind:toast · Next up, Copy English to All")
            : String(
                localized: "Copied the \(field.sentenceTitle) to \(locales.count) languages. In Review & Push.",
                comment: "kind:toast · Next up, Copy English to All"
            )
        navigator.toast = WorkspaceToast(message: ToastMessage(text: text, canUndo: true), undo: undo)
    }
}
