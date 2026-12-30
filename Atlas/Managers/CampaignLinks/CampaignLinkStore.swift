//
//  CampaignLinkStore.swift
//  Atlas
//

import Foundation
import Observation

/// The campaign links made in Atlas, the provider number of each account and
/// the links assistants suggest. JSON beside Analytics' other files, so
/// Remove All Keys and Data… takes it too; in memory without a directory
/// (tests, DEBUG scenes). Nothing here reaches Apple: a link is only an
/// address.
@MainActor
@Observable
final class CampaignLinkStore: AppKeyedStore {
    static let shared = CampaignLinkStore(directory: sharedDirectory)

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return URL.applicationSupportDirectory.appending(path: "Atlas/Analytics")
    }

    private(set) var file = CampaignLinksFile()
    @ObservationIgnored private let directory: URL?
    @ObservationIgnored var now: () -> Date = { .now }

    init(directory: URL? = nil) {
        self.directory = directory
        guard let directory, let data = try? Data(contentsOf: Self.location(in: directory)) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        file = (try? decoder.decode(CampaignLinksFile.self, from: data)) ?? CampaignLinksFile()
    }

    /// False in memory: tests and DEBUG scenes keep nothing.
    var keepsOnDisk: Bool { directory != nil }

    static func location(in directory: URL) -> URL {
        directory.appending(path: "campaign-links.json")
    }

    // MARK: - Provider number

    func providerNumber(for account: CampaignLinkAccount?) -> String? {
        account.flatMap { file.providers[$0.id] }
    }

    /// Keeps the account's number; nil forgets it.
    func setProviderNumber(_ number: String?, for account: CampaignLinkAccount) {
        change { $0.providers[account.id] = number }
    }

    // MARK: - Links

    func links(for appID: StoreApp.ID) -> AppCampaignLinks {
        file.apps[appID] ?? AppCampaignLinks()
    }

    /// Keeps a link, or gives back the one that has the name already.
    @discardableResult
    func add(name: String, page: CampaignLinkPage?, for app: StoreApp) -> CampaignLink {
        if let existing = links(for: app.id).link(named: name) { return existing }
        let link = CampaignLink(name: CampaignLinkName.cleaned(name), page: page, madeOn: now())
        update(app.id) { links in
            links.appName = app.name
            links.links.append(link)
            links.hidden.remove(link.id)
        }
        return link
    }

    /// Takes a name off the list, whether Atlas made the link or found it
    /// in Apple's reports. The address goes on working.
    func remove(named name: String, for appID: StoreApp.ID) {
        let key = CampaignLinkName.key(name)
        update(appID) { links in
            links.links.removeAll { $0.id == key }
            links.hidden.insert(key)
        }
    }

    /// Undo: `links` as they were before a removal.
    func restore(_ link: CampaignLink?, named name: String, for appID: StoreApp.ID) {
        update(appID) { links in
            links.hidden.remove(CampaignLinkName.key(name))
            if let link, links.link(named: link.name) == nil { links.links.append(link) }
        }
    }

    // MARK: - Suggestions

    /// Keeps a suggestion, in the place of the same name's.
    func suggest(_ suggestion: CampaignLinkSuggestion, for app: StoreApp) {
        update(app.id) { links in
            links.appName = app.name
            links.suggestions.removeAll { CampaignLinkName.key($0.name) == CampaignLinkName.key(suggestion.name) }
            links.suggestions.append(suggestion)
        }
    }

    func removeSuggestion(_ id: CampaignLinkSuggestion.ID, for appID: StoreApp.ID) {
        update(appID) { $0.suggestions.removeAll { $0.id == id } }
    }

    /// Dismiss's Undo.
    func restoreSuggestion(_ suggestion: CampaignLinkSuggestion, for appID: StoreApp.ID) {
        update(appID) { links in
            guard !links.suggestions.contains(where: { $0.id == suggestion.id }) else { return }
            links.suggestions.append(suggestion)
        }
    }

    // MARK: - Saving

    /// Replaces everything, without saving (DEBUG scenes, tests).
    func load(_ file: CampaignLinksFile) {
        self.file = file
    }

    private func update(_ appID: StoreApp.ID, _ body: (inout AppCampaignLinks) -> Void) {
        change { file in
            var links = file.apps[appID] ?? AppCampaignLinks()
            body(&links)
            file.apps[appID] = links.isEmpty ? nil : links
        }
    }

    private func change(_ body: (inout CampaignLinksFile) -> Void) {
        var changed = file
        body(&changed)
        guard changed != file else { return }
        file = changed
        save()
    }

    private func save() {
        guard let directory else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(file) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: Self.location(in: directory), options: .atomic)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = links(for: appID)
        update(appID) { $0 = AppCampaignLinks() }
        return { self.update(appID) { $0 = kept } }
    }
}
