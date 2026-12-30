//
//  FieldSuggestionStore.swift
//  Atlas
//

import Foundation
import Observation

/// Every app's field suggestions and what the person decided about them.
/// Store Page and App Information put their built-in checks' suggestions
/// here (`setBuiltIn`), assistants add theirs over MCP (`add`), and the
/// sections, the toolbar and the overview read them. Shared through the
/// SwiftUI environment, like `ChangeQueue`.
///
/// Rules:
/// - One open suggestion per field per source: a newer one from the same
///   source replaces the older.
/// - Dismissed and accepted suggestions stay out of the open ones; Restore
///   brings dismissed ones back.
/// - Whether a field already holds the value is up to the section, which
///   knows the field's current value (`shown(for:…)`).
@MainActor
@Observable
final class FieldSuggestionStore {
    private(set) var suggestions: [FieldSuggestion] = []
    private(set) var review = SuggestionReviewState()
    /// "Ask Claude Code…", while it waits or suggestions arrive.
    private(set) var request: AssistantSuggestionRequest?
    /// Suggest Everything, from Suggest Everything… until Done.
    private(set) var run: SuggestionRun?
    /// Set when the saved suggestions couldn't be read or written.
    private(set) var persistenceError: String?

    private var nextNumber = 1
    private var nextRunNumber = 1
    /// Open suggestions their section can't show, as it last worked out:
    /// the field already holds the value, or can't change now. Saved, so
    /// the counts are right before the section opens again.
    private(set) var hiddenIDs: Set<FieldSuggestion.ID> = []
    /// The sections whose own checks ran at least once for an app: until
    /// then a count of what's suggested there isn't the whole one. Saved.
    private(set) var checkedAreas: [StoreApp.ID: Set<SuggestionArea>] = [:]
    /// Whether a suggestion waits for its version to be editable again
    /// (`StoreVersionStore.waits`): it isn't left to review until then.
    @ObservationIgnored var waits: ((FieldSuggestion) -> Bool)?
    /// Runs stopped with Stop Receiving: their calls are refused.
    private var stoppedRunIDs: Set<SuggestionRun.ID> = []
    private let persistence: (any FieldSuggestionPersistence)?
    private let now: () -> Date

    init(persistence: (any FieldSuggestionPersistence)? = nil, suggestions: [FieldSuggestion] = [], now: @escaping () -> Date = Date.init) {
        self.persistence = persistence
        self.now = now
        self.suggestions = suggestions
        if let persistence, suggestions.isEmpty {
            do {
                let archive = try persistence.load()
                self.suggestions = archive.suggestions
                review = archive.review
                nextNumber = archive.nextNumber
                hiddenIDs = archive.hiddenIDs ?? []
                checkedAreas = archive.checkedAreas ?? [:]
            } catch {
                persistenceError = error.localizedDescription
            }
        }
    }

    // MARK: - Reading

    func isOpen(_ suggestion: FieldSuggestion) -> Bool {
        !review.dismissedIDs.contains(suggestion.id) && !review.acceptedIDs.contains(suggestion.id)
    }

    func isDismissed(_ suggestion: FieldSuggestion) -> Bool {
        review.dismissedIDs.contains(suggestion.id)
    }

    func isAccepted(_ suggestion: FieldSuggestion) -> Bool {
        review.acceptedIDs.contains(suggestion.id)
    }

    /// An app's suggestions in `scope` (every scope when nil), or in `area`.
    func all(for appID: StoreApp.ID, scope: SuggestionScope? = nil, area: SuggestionArea? = nil) -> [FieldSuggestion] {
        suggestions.filter { suggestion in
            suggestion.appID == appID
                && scope.map { suggestion.target.scope == $0 } ?? true
                && area.map { suggestion.target.scope.area == $0 } ?? true
        }
    }

    /// The open ones among `all`, from the sources `filter` shows.
    func open(for appID: StoreApp.ID, scope: SuggestionScope? = nil, area: SuggestionArea? = nil, filter: SuggestionSourceFilter = .all) -> [FieldSuggestion] {
        all(for: appID, scope: scope, area: area).filter { isOpen($0) && filter.includes($0.source) }
    }

    /// What's left to review, as the sections show it: open suggestions
    /// their section doesn't hide, one per field (the newest), without those
    /// that wait while Apple has the version. The toolbar's badges and the
    /// overview count these.
    func toReview(for appID: StoreApp.ID, area: SuggestionArea? = nil) -> [FieldSuggestion] {
        newestPerField(for: appID, area: area).filter { waits?($0) != true }
    }

    /// What waits until the version can change again, one per field.
    func waiting(for appID: StoreApp.ID, area: SuggestionArea? = nil) -> [FieldSuggestion] {
        newestPerField(for: appID, area: area).filter { waits?($0) == true }
    }

    private func newestPerField(for appID: StoreApp.ID, area: SuggestionArea?) -> [FieldSuggestion] {
        let showing = open(for: appID, area: area).filter { !hiddenIDs.contains($0.id) }
        var newest: [SuggestionTarget: FieldSuggestion] = [:]
        for suggestion in showing where newest[suggestion.target].map({ $0.createdAt <= suggestion.createdAt }) ?? true {
            newest[suggestion.target] = suggestion
        }
        return showing.filter { newest[$0.target]?.id == $0.id }
    }

    /// The suggestion a field shows: the newest open one `filter` lets
    /// through whose value isn't what the field already holds; none while
    /// they wait for the version.
    func shown(for target: SuggestionTarget, appID: StoreApp.ID, currentValue: String, filter: SuggestionSourceFilter = .all) -> FieldSuggestion? {
        newest(for: target, appID: appID, currentValue: currentValue, filter: filter).flatMap { waits?($0) == true ? nil : $0 }
    }

    /// The one `shown` will give the field once its version can change
    /// again; nil when none waits.
    func heldBack(for target: SuggestionTarget, appID: StoreApp.ID, currentValue: String) -> FieldSuggestion? {
        newest(for: target, appID: appID, currentValue: currentValue, filter: .all).flatMap { waits?($0) == true ? $0 : nil }
    }

    private func newest(
        for target: SuggestionTarget, appID: StoreApp.ID, currentValue: String, filter: SuggestionSourceFilter
    ) -> FieldSuggestion? {
        suggestions
            .filter { $0.appID == appID && $0.target == target && isOpen($0) && filter.includes($0.source) && $0.value != currentValue }
            .max { $0.createdAt < $1.createdAt }
    }

    /// Whether a section's own checks ran for the app, now or before.
    func hasChecked(_ area: SuggestionArea, for appID: StoreApp.ID) -> Bool {
        checkedAreas[appID]?.contains(area) == true
    }

    func suggestion(id: FieldSuggestion.ID) -> FieldSuggestion? {
        suggestions.first { $0.id == id }
    }

    func provenance(for target: SuggestionTarget, appID: StoreApp.ID) -> SuggestionProvenance? {
        review.provenance[SuggestionFieldKey(appID: appID, target: target)]
    }

    // MARK: - Adding

    /// Replaces an app's built-in suggestions in `scopes` with what the
    /// checks found now. Decisions about the same value carry over, since
    /// built-in ids come from the value.
    func setBuiltIn(_ found: [FieldSuggestion], appID: StoreApp.ID, scopes: Set<SuggestionScope>) {
        let kept = suggestions.filter { !($0.appID == appID && $0.source == .builtIn && scopes.contains($0.target.scope)) }
        let current = Dictionary(suggestions.map { ($0.id, $0) }) { first, _ in first }
        // A check that finds the same thing keeps the date it first did, so
        // "newest first" doesn't reshuffle on every edit.
        let found = found.map { suggestion in
            var suggestion = suggestion
            if let existing = current[suggestion.id] { suggestion.createdAt = existing.createdAt }
            return suggestion
        }
        let updated = kept + found
        let checked = checkedAreas[appID, default: []].union(scopes.map(\.area))
        guard updated != suggestions || checked != checkedAreas[appID, default: []] else { return }
        suggestions = updated
        checkedAreas[appID] = checked
        save()
    }

    /// An assistant's or the AI provider's suggestion. Replaces the open one
    /// from the same source for the same field; the same value again
    /// changes nothing, unless it comes with another reason, evidence or
    /// layers (details, how sure, gloss), which the open one takes (its id
    /// stays). `runID` is the Suggest
    /// Everything run it was sent with; `origin` the reason Atlas started the
    /// run it came from (a Look for Improvements run), kept on a new one.
    @discardableResult
    func add(
        appID: StoreApp.ID,
        target: SuggestionTarget,
        value: String,
        reason: String,
        source: SuggestionSource,
        evidence: [SuggestionEvidence] = [],
        layers: SuggestionLayers? = nil,
        runID: SuggestionRun.ID? = nil,
        origin: ChangeOrigin? = nil
    ) -> (suggestion: FieldSuggestion, outcome: SuggestionAddOutcome) {
        let sameField = suggestions.filter { $0.appID == appID && $0.target == target && $0.source == source && isOpen($0) }
        if var existing = sameField.first(where: { $0.value == value }) {
            noteRunArrival(of: target, appID: appID, source: source, runID: runID, suggestionID: existing.id)
            let newReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            let reasonChanged = !newReason.isEmpty && newReason != existing.reason
            let evidenceChanged = !evidence.isEmpty && evidence != existing.evidence
            let layersChanged = layers != nil && layers != existing.layers
            guard reasonChanged || evidenceChanged || layersChanged,
                  let index = suggestions.firstIndex(where: { $0.id == existing.id })
            else {
                return (existing, .unchanged)
            }
            if reasonChanged { existing.reason = newReason }
            if evidenceChanged { existing.evidence = evidence }
            if layersChanged { existing.layers = layers }
            suggestions[index] = existing
            save()
            return (existing, .updated)
        }
        let suggestion = FieldSuggestion(
            id: "sg_\(nextNumber)",
            appID: appID,
            target: target,
            value: value,
            reason: reason,
            source: source,
            evidence: evidence,
            layers: layers,
            createdAt: now(),
            origin: origin
        )
        nextNumber += 1
        let replacedIDs = Set(sameField.map(\.id))
        suggestions.removeAll { replacedIDs.contains($0.id) }
        suggestions.append(suggestion)
        if !noteRunArrival(of: target, appID: appID, source: source, runID: runID, suggestionID: suggestion.id) {
            noteArrival(of: suggestion)
        }
        save()
        return (suggestion, replacedIDs.isEmpty ? .queued : .replaced)
    }

    // MARK: - Natural version (board 77)

    /// Use Natural Version: the open suggestion's text becomes the
    /// assistant's natural version, MEANS what that means. Returns it as
    /// changed, or nil when it has none to use.
    @discardableResult
    func useNaturalVersion(_ id: FieldSuggestion.ID) -> FieldSuggestion? {
        replaceText(of: id) { suggestion in suggestion.layers?.usingNaturalVersion(over: suggestion.value) }
    }

    /// Its Undo: the text the assistant sent first.
    @discardableResult
    func undoNaturalVersion(_ id: FieldSuggestion.ID) -> FieldSuggestion? {
        replaceText(of: id) { suggestion in suggestion.layers?.undoingNaturalVersion() }
    }

    private func replaceText(
        of id: FieldSuggestion.ID, with change: (FieldSuggestion) -> (value: String, layers: SuggestionLayers)?
    ) -> FieldSuggestion? {
        guard let index = suggestions.firstIndex(where: { $0.id == id }), isOpen(suggestions[index]),
              let changed = change(suggestions[index]) else { return nil }
        suggestions[index].value = changed.value
        suggestions[index].layers = changed.layers
        save()
        return suggestions[index]
    }

    // MARK: - Withdrawing

    /// An assistant takes back its own open suggestions: they're gone, as
    /// if never sent. Returns the ones removed.
    @discardableResult
    func withdraw(_ ids: some Sequence<FieldSuggestion.ID>) -> [FieldSuggestion] {
        let ids = Set(ids)
        let removed = suggestions.filter { ids.contains($0.id) }
        guard !removed.isEmpty else { return [] }
        suggestions.removeAll { ids.contains($0.id) }
        hiddenIDs.subtract(ids)
        review.dismissedIDs.subtract(ids)
        save()
        return removed
    }

    // MARK: - Deciding

    func dismiss(_ ids: some Sequence<FieldSuggestion.ID>) {
        let ids = Set(ids)
        guard !ids.isSubset(of: review.dismissedIDs) else { return }
        review.dismissedIDs.formUnion(ids)
        save()
    }

    /// "Restore n Dismissed".
    func restore(_ ids: some Sequence<FieldSuggestion.ID>) {
        let ids = Set(ids)
        guard !ids.isDisjoint(with: review.dismissedIDs) else { return }
        review.dismissedIDs.subtract(ids)
        save()
    }

    /// The suggestion's value went into its field, which held
    /// `previousValue` before.
    func markAccepted(_ suggestion: FieldSuggestion, previousValue: String, isForEditing: Bool = false) {
        review.acceptedIDs.insert(suggestion.id)
        review.dismissedIDs.remove(suggestion.id)
        review.provenance[SuggestionFieldKey(appID: suggestion.appID, target: suggestion.target)] = SuggestionProvenance(
            suggestionID: suggestion.id,
            source: suggestion.source,
            value: suggestion.value,
            previousValue: previousValue,
            isForEditing: isForEditing
        )
        save()
    }

    /// The provenance line's Undo: the suggestion is open again. Returns
    /// what the field should go back to.
    func undoAcceptance(of target: SuggestionTarget, appID: StoreApp.ID) -> SuggestionProvenance? {
        let key = SuggestionFieldKey(appID: appID, target: target)
        guard let provenance = review.provenance.removeValue(forKey: key) else { return nil }
        review.acceptedIDs.remove(provenance.suggestionID)
        save()
        return provenance
    }

    /// Forgets who suggested values in `area` that are no longer waiting to
    /// be pushed (pushed, discarded, or typed back), so an edit made later
    /// doesn't read "Edited from …".
    func pruneProvenance(appID: StoreApp.ID, area: SuggestionArea, keeping pending: Set<SuggestionTarget>) {
        let stale = review.provenance.keys.filter { $0.appID == appID && $0.target.scope.area == area && !pending.contains($0.target) }
        guard !stale.isEmpty else { return }
        for key in stale {
            review.provenance.removeValue(forKey: key)
        }
        save()
    }

    /// Accept All's Undo puts every decision back.
    func restoreReview(_ state: SuggestionReviewState) {
        guard review != state else { return }
        review = state
        save()
    }

    // MARK: - What the sections show

    /// A section worked out what it shows: the open suggestions for any
    /// other field are hidden until it says otherwise. One that arrives
    /// later counts until the section looks at it.
    func noteShown(_ shown: [FieldSuggestion], appID: StoreApp.ID, area: SuggestionArea) {
        let shownTargets = Set(shown.map(\.target))
        let hidden = open(for: appID, area: area).filter { !shownTargets.contains($0.target) }.map(\.id)
        let inArea = all(for: appID, area: area).map(\.id)
        let updated = hiddenIDs.subtracting(inArea).union(hidden).intersection(suggestions.map(\.id))
        guard updated != hiddenIDs else { return }
        hiddenIDs = updated
        save()
    }

    // MARK: - Asking an assistant

    /// "Ask Claude Code…": the prompt is copied; suggestions from `client`
    /// for `appID` count toward the request from now on.
    func beginRequest(appID: StoreApp.ID, area: SuggestionArea, client: String, prompt: String) {
        request = AssistantSuggestionRequest(appID: appID, area: area, client: client, prompt: prompt, startedAt: now())
    }

    /// The assistant said how many it will send in all.
    func noteExpectedTotal(_ total: Int, client: String, appID: StoreApp.ID) {
        guard request?.client == client, request?.appID == appID, total > 0 else { return }
        request?.total = total
    }

    func cancelRequest() {
        request = nil
    }

    /// Ends the request and returns it, for the toast with the total.
    func finishRequest() -> AssistantSuggestionRequest? {
        defer { request = nil }
        return request
    }

    private func noteArrival(of suggestion: FieldSuggestion) {
        guard case let .assistant(client) = suggestion.source, request?.client == client, request?.appID == suggestion.appID else { return }
        request?.received += 1
    }

    // MARK: - Suggest Everything

    /// Suggest Everything…: the prompt is copied and the run waits for
    /// `client` to announce its plan.
    func beginRun(appID: StoreApp.ID, client: String, prompt: String) {
        run = SuggestionRun(id: nextRunID(), appID: appID, client: client, prompt: prompt, phase: .waiting, startedAt: now(), lastActivityAt: now())
    }

    /// `begin_suggestions`: the assistant's plan. It takes over the run
    /// Suggest Everything… left waiting for the same app and client, else
    /// starts its own; an empty plan is over at once. `begin_translation`
    /// starts a `.translation` run with its `languages`, which goes on until
    /// each language has ended, even without fields (captions only).
    @discardableResult
    func startRun(
        appID: StoreApp.ID, client: String, plan: [SuggestionTarget], kind: SuggestionRun.Kind = .everything, languages: [String] = []
    ) -> SuggestionRun {
        var started = run.flatMap { $0.phase == .waiting && $0.appID == appID && $0.client == client ? $0 : nil }
            ?? SuggestionRun(id: nextRunID(), appID: appID, client: client, prompt: "", phase: .waiting, startedAt: now(), lastActivityAt: now())
        var planned: [SuggestionTarget] = []
        for target in plan where !planned.contains(target) {
            planned.append(target)
        }
        started.plan = planned
        started.kind = kind
        started.languages = languages
        started.endedLanguages = []
        started.phase = planned.isEmpty && languages.isEmpty ? .finished : .running
        started.lastActivityAt = now()
        run = started
        return started
    }

    /// `end_suggestions`: what arrived is all there is.
    func endRun(id: SuggestionRun.ID) {
        guard run?.id == id, run?.isRunning == true else { return }
        run?.phase = .finished
    }

    /// `end_suggestions` with a locale: one of a translation's languages is
    /// done; the run finishes with its last. Nil when no such run goes on
    /// or the language isn't one of its.
    @discardableResult
    func endLanguage(_ code: String, inRun id: SuggestionRun.ID) -> SuggestionRun? {
        guard var run, run.id == id, run.isRunning, run.endLanguage(code, at: now()) else { return nil }
        if run.isComplete { run.phase = .finished }
        self.run = run
        return run
    }

    /// Stop Receiving: what arrived stays; calls with the run are refused.
    func stopRun() {
        guard let id = run?.id, run?.isRunning == true else { return }
        run?.phase = .stopped
        stoppedRunIDs.insert(id)
    }

    /// Done, or Cancel while it waits. A run still going stops first.
    func dismissRun() {
        stopRun()
        run = nil
    }

    func isStopped(_ id: SuggestionRun.ID) -> Bool {
        stoppedRunIDs.contains(id)
    }

    /// What the run brought that the person hasn't accepted or dismissed:
    /// the card's Accept All (n).
    func toReview(in run: SuggestionRun) -> [FieldSuggestion] {
        run.suggestionIDs.compactMap(suggestion(id:)).filter { isOpen($0) && waits?($0) != true }
    }

    /// A field the run's assistant settled without a suggestion, because it
    /// already held the value or the value went in as a change: it counts
    /// as arrived.
    func noteSettled(_ target: SuggestionTarget, appID: StoreApp.ID, source: SuggestionSource, runID: SuggestionRun.ID?) {
        noteRunArrival(of: target, appID: appID, source: source, runID: runID, suggestionID: nil)
    }

    /// Counts a field toward the run when it's sent with the run's id or
    /// was planned, while the run goes on.
    @discardableResult
    private func noteRunArrival(
        of target: SuggestionTarget,
        appID: StoreApp.ID,
        source: SuggestionSource,
        runID: SuggestionRun.ID?,
        suggestionID: FieldSuggestion.ID?
    ) -> Bool {
        guard case let .assistant(client) = source, var run, run.isRunning, run.appID == appID, run.client == client,
              runID == run.id || (runID == nil && run.plan.contains(target)) else { return false }
        run.noteArrival(of: target, suggestionID: suggestionID, at: now())
        if run.isComplete { run.phase = .finished }
        self.run = run
        return true
    }

    private func nextRunID() -> SuggestionRun.ID {
        defer { nextRunNumber += 1 }
        return "run_\(nextRunNumber)"
    }

    // MARK: - Storage

    private func save() {
        guard let persistence else { return }
        do {
            try persistence.save(FieldSuggestionArchive(
                suggestions: suggestions, review: review, nextNumber: nextNumber, hiddenIDs: hiddenIDs, checkedAreas: checkedAreas
            ))
            persistenceError = nil
        } catch {
            persistenceError = error.localizedDescription
        }
    }
}
