//
//  OverviewPerformer+Fixes.swift
//  Atlas
//

import Foundation

/// The fixes the Overview makes itself. Each waits in Review & Push, and
/// its toast offers Undo.
extension OverviewPerformer {
    private var editor: OverviewListingEditor {
        OverviewListingEditor(app: app, changes: changes, suggestions: suggestions, storePage: storePage)
    }

    func accept(_ ids: [FieldSuggestion.ID]) async {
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

    /// The primary language's `field` into each of `codes`.
    func copyPrimary(_ field: ListingField, to codes: [String]) async {
        guard let written = await editor.write(field, in: codes, value: { listing, _ in listing.value(field, in: listing.primaryLocale) }) else {
            navigator.open(.storePage, appID: app.id)
            return
        }
        let text = written.count == 1
            ? String(localized: "Copied the \(field.sentenceTitle) to 1 language. In Review & Push.", comment: "kind:toast · a link copied from the primary language")
            : String(
                localized: "Copied the \(field.sentenceTitle) to \(written.count) languages. In Review & Push.",
                comment: "kind:toast · a link copied from the primary language"
            )
        navigator.toast = WorkspaceToast(message: ToastMessage(text: text, canUndo: true), undo: written.undo)
    }

    /// "1.2.1" becomes "1.2.2" in each language's What's New.
    func fixWhatsNew(from old: String, to new: String, locales: [String], riskID: ReviewRisk.ID) async {
        let written = await editor.write(.whatsNew, in: locales) { _, text in WhatsNewVersionMention.replacing(old, with: new, in: text) }
        guard let written else {
            navigator.open(.storePage, intent: locales.first.map { .showLanguage($0) }, appID: app.id)
            return
        }
        let row = OverviewRiskText.whatsNewFixed(riskID: riskID, version: new, count: written.count)
        fixed.add(row, for: app.id)
        let text = written.count == 1
            ? String(localized: "Fixed What’s New in 1 language. In Review & Push.", comment: "kind:toast · Fix It on the Overview")
            : String(localized: "Fixed What’s New in \(written.count) languages. In Review & Push.", comment: "kind:toast · Fix All on the Overview")
        navigator.toast = WorkspaceToast(message: ToastMessage(text: text, canUndo: true), undo: written.undo, unfixes: row.id)
    }

    /// Save Link: in every language that used the broken one.
    func saveLink(_ fix: OverviewLinkFix, to address: String) async {
        // The page opens again at the same address: nothing to write.
        if address == fix.url {
            fixed.add(fix.fixedRow, for: app.id)
            await checkAgain()
            return
        }
        guard let written = await editor.write(fix.field, in: fix.locales, value: { _, _ in address }) else {
            navigator.open(.storePage, intent: fix.locales.first.map { .showLanguage($0) }, appID: app.id)
            return
        }
        fixed.add(fix.fixedRow, for: app.id)
        let text = String(localized: "Link saved. In Review & Push.", comment: "kind:toast · Save Link on the Overview")
        navigator.toast = WorkspaceToast(message: ToastMessage(text: text, canUndo: true), undo: written.undo, unfixes: fix.fixedRow.id)
    }

    /// Restore…: the earlier screenshots, texts or prices go to Review &
    /// Push.
    func restore(_ change: MeasuredChange, records: [PushRecord], push: PushController?) async {
        guard let push, let message = await ResultRestorer.restore(change, records: records, push: push, queue: changes) else { return }
        ResultDecisionStore.shared.keep(change.id)
        navigator.toast = WorkspaceToast(message: message)
    }

    /// The questions are saved: what the version still needs, if anything.
    /// Age Rating went to Apple, not to Review & Push, so the App Review
    /// checks read the app again.
    func questionsSaved(_ count: Int) {
        let saved = count == 1
            ? String(localized: "1 answer saved.", comment: "kind:toast · Apple’s questions")
            : String(localized: "\(count) answers saved.", comment: "kind:toast · Apple’s questions")
        var text = saved
        if let release, release.phase == .prepare, !release.submissionBlockers.contains(where: \.stopsSubmit) {
            text += " " + String(localized: "\(release.versionString) can be submitted.", comment: "kind:toast · Apple’s questions, after “4 answers saved.”")
        }
        navigator.toast = WorkspaceToast(message: ToastMessage(text: text))
        Task { await checkAgain() }
    }
}
