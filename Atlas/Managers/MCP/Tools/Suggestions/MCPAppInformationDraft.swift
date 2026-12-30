//
//  MCPAppInformationDraft.swift
//  Atlas
//

import Foundation

/// One app's General, App Tags, Age Rating, Accessibility, App Privacy URLs and App
/// Review values as an assistant sees them: the next version's
/// (`MCPVersionTarget`), with everything already queued laid on top, as App
/// Information shows them. The demo password is never read.
@MainActor
struct MCPAppInformationDraft {
    let app: StoreApp
    let slots: AppInformationSlotValues

    var content: AppInformationContent { slots.content }
    var builder: AppInformationChangeBuilder { slots.builder }
    var general: GeneralValues { slots.general }
    /// Which version these values are.
    private(set) var versionTarget = MCPVersionTarget()
    /// The next version, while App Store Connect doesn't have it: what's
    /// written into it is queued tied to it, and starts it.
    var queuedVersion: QueuedAppVersion? { versionTarget.local }

    /// Accessibility is read only when `includesAccessibility`, App
    /// Privacy's URLs only when `includesPrivacyURLs`, and Apple's tags only
    /// when `includesTags`; what can't be read can't take suggestions.
    /// The next version, or the one `version` names; `reach` says which it
    /// may name besides a next one.
    static func load(
        app identifier: String,
        version: String? = nil,
        reach: MCPVersionTarget.Reach = .next,
        in workspace: MCPWorkspace,
        includesAccessibility: Bool = true,
        includesPrivacyURLs: Bool = false,
        includesTags: Bool = false
    ) async throws -> MCPAppInformationDraft {
        let app = try await workspace.app(matching: identifier)
        let services = workspace.services.appInformation
        var content: AppInformationContent
        let target: MCPVersionTarget
        do {
            content = try await services.content(for: app, versionID: nil)
            workspace.versions?.note(content, for: app.id)
            let versions = content.versions.isEmpty ? [content.version].compactMap(\.self) : content.versions
            target = try MCPVersionTarget.resolve(version, reach: reach, among: versions, app: app, in: workspace.changes)
            if let id = target.versionID, id != content.version?.id { content = try await services.content(for: app, versionID: id) }
            // App Review details can change at any time: before the next
            // version is started, they stay with the one App Store Connect
            // has, as on App Information.
            if let local = target.local {
                content = local.appInformationContent(from: content, keepsReview: target.localState == .notStarted)
            }
        } catch let error as MCPToolError {
            throw error
        } catch {
            throw MCPToolError.unavailable(String(localized: "Couldn’t read \(app.name)’s app information: \(error.localizedDescription)"))
        }
        let accessibility = includesAccessibility ? try? await services.accessibility(for: app) : nil
        var privacyURLs = includesPrivacyURLs ? try? await services.privacyURLs(for: app) : nil
        if let local = target.local, let base = privacyURLs { privacyURLs = local.privacyURLsContent(from: base) }
        // Without the app info: only the page's preview needs its texts.
        let tags = includesTags ? try? await services.appTags(for: app, appInfoID: nil) : nil
        if let tags { workspace.changes.noteAppTags(tags.tags, for: app.id) }
        let builder = AppInformationChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version?.versionString)
        var draft = MCPAppInformationDraft(
            app: app,
            slots: AppInformationSlotValues(
                content: content, accessibility: accessibility, builder: builder, changes: [], privacyURLs: privacyURLs, tags: tags
            )
        )
        draft.versionTarget = target
        return draft.with(changes: draft.queuedChanges(in: workspace.changes))
    }

    /// The same values with `changes` queued instead.
    func with(changes: [PendingChange]) -> MCPAppInformationDraft {
        var draft = MCPAppInformationDraft(
            app: app,
            slots: AppInformationSlotValues(
                content: content, accessibility: slots.accessibility, builder: builder, changes: changes, privacyURLs: slots.privacyURLs,
                tags: slots.tags
            )
        )
        draft.versionTarget = versionTarget
        return draft
    }

    /// What's queued for these values: App Information's changes, and a
    /// new version's own, which wait with it under its row in Review &
    /// Push (read here as App Information's again).
    func queuedChanges(in queue: ChangeQueue) -> [PendingChange] {
        let information = queue.changes(for: app.id, section: .appInformation)
        guard let queuedVersion else { return information }
        return information + queue.changes(for: app.id).filter(queuedVersion.isTied).map { change in
            var change = change
            change.section = .appInformation
            return change
        }
    }

    /// Queues `change`: waiting with the next version when it writes into
    /// one App Store Connect doesn't have. Content rights do too, since they
    /// change only with a new version.
    func queue(_ change: PendingChange, in queue: ChangeQueue) {
        let isContentRights = change.id == builder.changeID(.general, AppInformationChangeBuilder.GeneralKey.contentRights)
        queue.upsert(contentsOf: [change], waitingFor: queuedVersion, always: isContentRights, showsPlatform: versionTarget.showsPlatform)
    }

    /// The field's value as shown, as stored (categories by id).
    func value(_ field: AppInformationSuggestionField) -> String {
        slots.value(.field(field))
    }

    /// App Store Connect's value, before anything queued.
    func liveValue(_ field: AppInformationSuggestionField) -> String {
        slots.liveValue(.field(field))
    }

    /// Fields Apple doesn't let change while the version is in review or
    /// live.
    func isLocked(_ field: AppInformationSuggestionField) -> Bool {
        !content.canEdit(field)
    }

    var versionJSON: JSONValue {
        guard let version = content.version else { return .null }
        if let local = versionTarget.localJSON { return local }
        var json: [String: JSONValue] = [
            "versionString": .string(version.versionString),
            "state": .string(version.state.title),
            "editable": .bool(version.isEditable),
        ]
        if let reason = version.listingVersion.lockReason { json["note"] = .string(reason) }
        return .object(json)
    }

    /// "Lumen Journal · App Review · Notes".
    func target(_ field: AppInformationSuggestionField?) -> String {
        [app.name, field?.page.title, field?.title].compactMap(\.self).joined(separator: " · ")
    }
}
