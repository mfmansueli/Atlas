//
//  WaysToPaySuggestionStore.swift
//  Atlas
//

import Foundation
import Observation

/// The assistants' open ideas for Ways to Pay, kept per app: the MCP tool
/// adds them and the product's page shows them.
@MainActor
@Observable
final class WaysToPaySuggestionStore: AppKeyedStore {
    static let shared = WaysToPaySuggestionStore(directory: sharedDirectory)

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return PriceChangeHistoryStore.defaultDirectory
    }

    private var lists: [StoreApp.ID: [WaysToPaySuggestion]] = [:]
    @ObservationIgnored private let directory: URL?

    init(directory: URL? = nil) {
        self.directory = directory
    }

    func suggestions(for appID: StoreApp.ID) -> [WaysToPaySuggestion] {
        if let list = lists[appID] { return list }
        let list = fileURL(for: appID).flatMap(Self.read) ?? []
        lists[appID] = list
        return list
    }

    func suggestion(for appID: StoreApp.ID, productID: String, way: WayToPay) -> WaysToPaySuggestion? {
        suggestions(for: appID).last { $0.productID == productID && $0.way == way }
    }

    /// The ideas to decide on: not the ones whose card has a change waiting
    /// in Review & Push already.
    func openCount(for appID: StoreApp.ID, changes: ChangeQueue) -> Int {
        suggestions(for: appID).count { changes.change(id: $0.way.changeID(subscriptionID: $0.productID)) == nil }
    }

    /// A new idea for the same card takes the place of the one there.
    func add(_ suggestion: WaysToPaySuggestion, for appID: StoreApp.ID) {
        update(appID) { list in
            list.removeAll { $0.productID == suggestion.productID && $0.way == suggestion.way }
            list.append(suggestion)
        }
    }

    /// Takes the matching ones back; how many there were.
    @discardableResult
    func remove(from appID: StoreApp.ID, where matches: (WaysToPaySuggestion) -> Bool) -> Int {
        let count = suggestions(for: appID).count(where: matches)
        if count > 0 { update(appID) { $0.removeAll(where: matches) } }
        return count
    }

    private func update(_ appID: StoreApp.ID, _ change: (inout [WaysToPaySuggestion]) -> Void) {
        var list = suggestions(for: appID)
        change(&list)
        lists[appID] = list
        if let url = fileURL(for: appID) { Self.write(list, to: url) }
    }

    // MARK: - Files

    private func fileURL(for appID: StoreApp.ID) -> URL? {
        directory?.appending(path: "ways-to-pay-\(appID).json")
    }

    private static func read(_ url: URL) -> [WaysToPaySuggestion]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode([WaysToPaySuggestion].self, from: data)
    }

    private static func write(_ list: [WaysToPaySuggestion], to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? encoder.encode(list).write(to: url, options: .atomic)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = suggestions(for: appID)
        update(appID) { $0 = [] }
        return { self.update(appID) { $0 = kept } }
    }
}
