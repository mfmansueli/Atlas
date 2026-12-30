//
//  LocalDataStore.swift
//  Atlas
//

import Foundation

/// What Atlas keeps on this Mac, for Settings → Privacy & Data: the size
/// of what can be made again (rendered images, App Store ratings), clearing
/// it, and Remove All Keys and Data…. DEBUG scenes and the tests' host
/// share the person's container, so there nothing is ever deleted: the
/// calls are only counted.
@MainActor
final class LocalDataStore {
    static let shared = LocalDataStore()

    /// Made again when needed: renders, downloaded images and the ratings
    /// cache.
    let cachesDirectory: URL
    /// Where everything else Atlas keeps is: drafts, suggestions, history,
    /// runs. Only `supportItems` in it are removed, never the rest.
    let supportDirectory: URL

    /// Atlas's own files and folders in Application Support, by name.
    static let supportItems = [
        "Atlas", "AppPrivacy", "FieldSuggestions.json", "MachineTranslations.json", "PendingChanges.json", "PushHistory.json",
        "StoreVersionDrafts.json",
    ]
    /// Working files in the temporary folder, by name.
    static let temporaryItems = ["Atlas-Attachments", "AtlasAutopilot", "Atlas-RemoteVideos"]
    /// The settings, and whose they are; nil `defaultsDomain` keeps them.
    private let defaults: UserDefaults
    private let defaultsDomain: String?
    private let temporaryDirectory: URL
    /// Apple's answers the system kept for repeated requests.
    private let clearResponses: @MainActor () -> Void
    /// How long Claude Code has to forget Atlas before the rest goes on.
    var assistantTimeout: Duration = .seconds(15)
    let isLive: Bool
    private(set) var clearedCaches = 0
    private(set) var removedEverything = 0

    init(
        cachesDirectory: URL = URL.cachesDirectory.appending(path: "Atlas", directoryHint: .isDirectory),
        supportDirectory: URL = URL.applicationSupportDirectory,
        temporaryDirectory: URL = URL.temporaryDirectory,
        defaults: UserDefaults = .standard,
        defaultsDomain: String? = Bundle.main.bundleIdentifier,
        isLive: Bool = LocalDataStore.defaultIsLive,
        clearResponses: @escaping @MainActor () -> Void = { URLCache.shared.removeAllCachedResponses() }
    ) {
        self.cachesDirectory = cachesDirectory
        self.supportDirectory = supportDirectory
        self.temporaryDirectory = temporaryDirectory
        self.defaults = defaults
        self.defaultsDomain = defaultsDomain
        self.isLive = isLive
        self.clearResponses = clearResponses
    }

    static var defaultIsLive: Bool {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return false }
        #endif
        return true
    }

    /// The caches' size in bytes, read off the main thread.
    func cacheSize() async -> Int64 {
        let directory = cachesDirectory
        return await Task.detached { LocalDataStore.size(of: directory) }.value
    }

    nonisolated static func size(of directory: URL) -> Int64 {
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .isRegularFileKey]
        guard let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: keys) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in files {
            guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            total += Int64(values.totalFileAllocatedSize ?? 0)
        }
        return total
    }

    func clearCaches() {
        clearedCaches += 1
        guard isLive else { return }
        try? FileManager.default.removeItem(at: cachesDirectory)
        // Its downloaded images and movies are in the caches folder; what
        // memory knows of them goes too.
        RemoteImageCache.shared.forgetMemory()
        RemoteVideoCache.shared.forgetMemory()
    }

    /// Atlas's entry in the assistants' settings (where it may write),
    /// every secret in the Keychain (App Store Connect keys, API keys, the
    /// paired assistants' tokens, App Review passwords), then every file
    /// and setting Atlas keeps. Nothing changes in App Store Connect; what
    /// can't be removed is in `LocalDataLeftovers`. The caller quits after.
    func removeEverything(_ owners: LocalDataOwners) async {
        removedEverything += 1
        guard isLive else { return }
        #if DEBUG
        // The tests' host has the person's own container and settings.
        if UnitTestHost.isRunning, defaultsDomain == Bundle.main.bundleIdentifier { return }
        #endif
        // First, while the helper's path and the folders' access are known.
        await forgetAtlas(in: owners)
        for key in owners.session.keys {
            try? owners.session.remove(keyID: key.keyID)
        }
        for client in owners.server.pairedClients {
            owners.server.revoke(client.id)
        }
        owners.keyAssistant.remove()
        try? owners.translation.removeAllAPIKeys()
        // Whatever else is there: the App Review demo passwords, and
        // secrets of pairings or providers Atlas no longer lists.
        try? owners.secrets.removeAll()
        owners.loginItem?.setEnabled(false)
        for name in Self.supportItems {
            try? FileManager.default.removeItem(at: supportDirectory.appending(path: name))
        }
        for name in Self.temporaryItems {
            try? FileManager.default.removeItem(at: temporaryDirectory.appending(path: name))
        }
        try? FileManager.default.removeItem(at: cachesDirectory)
        clearResponses()
        if let defaultsDomain { defaults.removePersistentDomain(forName: defaultsDomain) }
    }

    /// Takes Atlas out of Claude for Mac's, Cursor's and Claude Code's
    /// settings. Claude Code is asked through the helper, which may not
    /// answer: the rest doesn't wait for it longer than `assistantTimeout`.
    private func forgetAtlas(in owners: LocalDataOwners) async {
        for assistant in ConnectableAssistant.allCases where assistant != .claudeCode {
            owners.connector.config.removeAtlas(from: assistant)
        }
        guard owners.launcher.installedHelperURL != nil else { return }
        var isDone = false
        let task = Task {
            await owners.launcher.unregisterAtlas()
            isDone = true
        }
        let clock = ContinuousClock()
        let deadline = clock.now + assistantTimeout
        while !isDone, clock.now < deadline {
            try? await Task.sleep(for: .milliseconds(50))
        }
        task.cancel()
    }
}
