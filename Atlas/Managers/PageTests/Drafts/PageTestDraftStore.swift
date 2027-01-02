//
//  PageTestDraftStore.swift
//  Atlas
//

import Foundation

/// The page tests being prepared on this Mac, one per app. What's changed
/// stays while Atlas is open; Save for Later writes it to
/// `Application Support/Atlas/PageTests/<appID>.json`, which survives a
/// relaunch. DEBUG scenes and unit tests keep it in memory.
@MainActor
final class PageTestDraftStore {
    static let shared = PageTestDraftStore(folder: defaultFolder)

    private let folder: URL?
    private var kept: [StoreApp.ID: PageTestKept] = [:]
    /// Changes not saved for later yet.
    private var working: [StoreApp.ID: PageTestDraft] = [:]

    init(folder: URL? = nil) {
        self.folder = folder
    }

    private static var defaultFolder: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return URL.applicationSupportDirectory.appending(path: "Atlas/PageTests", directoryHint: .isDirectory)
    }

    func kept(for appID: StoreApp.ID) -> PageTestKept {
        if let kept = kept[appID] { return kept }
        let read = file(for: appID).flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(PageTestKept.self, from: $0) }
        kept[appID] = read ?? PageTestKept()
        return read ?? PageTestKept()
    }

    /// The test as it was left: with what isn't saved yet, if anything.
    func draft(for appID: StoreApp.ID) -> PageTestDraft {
        working[appID] ?? kept(for: appID).draft ?? PageTestDraft()
    }

    /// Keeps a change while Atlas is open.
    func keep(_ draft: PageTestDraft, for appID: StoreApp.ID) {
        working[appID] = draft
    }

    /// Save for Later.
    func save(_ draft: PageTestDraft, for appID: StoreApp.ID) throws {
        var all = kept(for: appID)
        all.draft = draft
        try write(all, for: appID)
        working[appID] = nil
    }

    /// The test is at Apple, or was given up: nothing is left of it here.
    func clear(for appID: StoreApp.ID) {
        working[appID] = nil
        var all = kept(for: appID)
        guard all.draft != nil else { return }
        all.draft = nil
        try? write(all, for: appID)
    }

    /// New Page Test, after one whose version was used.
    func close(testID: String, for appID: StoreApp.ID) {
        var all = kept(for: appID)
        all.closedTestID = testID
        try? write(all, for: appID)
    }

    /// The files the app's test needs, saved or not.
    func filePaths(for appID: StoreApp.ID) -> Set<String> {
        (working[appID]?.filePaths ?? []).union(kept(for: appID).draft?.filePaths ?? [])
    }

    // MARK: - File

    private func file(for appID: StoreApp.ID) -> URL? {
        folder?.appending(path: "\(appID).json")
    }

    private func write(_ all: PageTestKept, for appID: StoreApp.ID) throws {
        if let folder, let file = file(for: appID) {
            if all.isEmpty {
                try? FileManager.default.removeItem(at: file)
            } else {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try encoder.encode(all).write(to: file, options: .atomic)
            }
        }
        kept[appID] = all
    }
}
