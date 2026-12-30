//
//  LocalDataRemovalTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Remove All Keys and Data…", on fakes and folders made for the test:
/// every key, password and token goes, Atlas leaves the assistants'
/// settings, and its files, caches and settings are deleted. The Mac's own
/// Keychain, container and helper are never touched.
@MainActor
@Suite("Remove all keys and data")
struct LocalDataRemovalTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "LocalDataRemovalTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    private let suite = "LocalDataRemovalTests.\(UUID().uuidString)"
    private let clock = TestClock()
    private let secrets = InMemorySecretStore()
    private let credentials = FakeCredentialsStore(stored: [TestKeys.credentials(), TestKeys.credentials(keyID: "7QK2M8ZP1D")])
    private let config = InMemoryAssistantConfig()
    private let runner = FakeUnixScriptRunner()
    private let loginItem = LoginItem.inMemory(isEnabled: true)

    private var support: URL { folder.appending(path: "Support", directoryHint: .isDirectory) }
    private var caches: URL { folder.appending(path: "Caches", directoryHint: .isDirectory) }
    private var temporary: URL { folder.appending(path: "Temporary", directoryHint: .isDirectory) }

    private func fill() throws {
        for name in LocalDataStore.supportItems {
            try write(support.appending(path: name))
        }
        try write(support.appending(path: "Someone else.json"))
        for name in LocalDataStore.temporaryItems {
            try write(temporary.appending(path: name))
        }
        try write(caches.appending(path: "render.png"))
    }

    private func write(_ url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("atlas".utf8).write(to: url)
    }

    private func names(in directory: URL) -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: directory.path())) ?? []
    }

    private func owners() throws -> LocalDataOwners {
        let server = MCPTestFixtures.controller(server: FakeLocalHTTPServer(), secrets: secrets, clock: clock)
        let cursor = try #require(server.connectionCredentials(for: .cursor))
        _ = server.connectionCredentials(for: .claudeCode)
        try config.addAtlas(to: .cursor, token: cursor.token, bridgePath: "/atlas-mcp")
        let translation = TranslationPreferences(defaults: nil, secrets: secrets)
        let keyAssistant = KeyAssistantController(service: StubKeyAssistantService(), secrets: secrets, defaults: nil)
        try keyAssistant.save(
            KeyAssistantConfiguration(vendor: .anthropic, model: AIProviderVendor.anthropic.assistantModels(available: [])[0], keySuffix: ""),
            key: "sk-ant-api03-test-key-4f2Q"
        )
        // An App Review demo account's password, and a token nobody lists.
        try secrets.setSecret("demo password", named: "appReview.6450000001")
        try secrets.setSecret("left behind", named: "mcp.client.gone")
        return LocalDataOwners(
            session: AppSession(store: credentials), translation: translation, server: server, keyAssistant: keyAssistant, secrets: secrets,
            connector: AssistantConnector(config: config, apps: PretendAssistantApps(installed: [.cursor]), folders: AssistantProjectFolders(defaults: nil)),
            launcher: ClaudeCodeTestFixtures.launcher(assistants: server, runner: runner, clock: clock), loginItem: loginItem
        )
    }

    private func store(isLive: Bool = true, cleared: @escaping @MainActor () -> Void = {}) throws -> LocalDataStore {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.set("Lumen", forKey: "glossary")
        let store = LocalDataStore(
            cachesDirectory: caches, supportDirectory: support, temporaryDirectory: temporary, defaults: defaults, defaultsDomain: suite,
            isLive: isLive, clearResponses: cleared
        )
        store.assistantTimeout = .seconds(2)
        return store
    }

    @Test func everythingAtlasSavedGoes() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try fill()
        let owners = try owners()
        var clearedResponses = 0
        let store = try store { clearedResponses += 1 }
        await store.removeEverything(owners)

        #expect(credentials.stored.isEmpty)
        #expect(owners.session.keys.isEmpty)
        #expect(!owners.keyAssistant.isReady, "The AI Assistants key goes too")
        #expect(owners.server.pairedClients.isEmpty)
        for name in ["appReview.6450000001", "mcp.client.gone"] {
            #expect(try secrets.secret(named: name) == nil, "\(name)")
        }
        #expect(config.token(of: .cursor) == nil)
        #expect(!loginItem.isEnabled)
        #expect(names(in: support) == ["Someone else.json"])
        #expect(names(in: temporary).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: caches.path()))
        #expect(clearedResponses == 1)
        #expect(UserDefaults(suiteName: suite)?.string(forKey: "glossary") == nil)
    }

    @Test func claudeCodeIsToldToForgetAtlas() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try await store().removeEverything(owners())
        let arguments = try #require(runner.lastRunArguments)
        #expect(arguments.contains("remove"))
        #expect(arguments.contains(MCPEndpoint.serverName))
    }

    /// A helper that never answers doesn't keep the keys on the Mac.
    @Test func aHelperThatNeverAnswersDoesntHoldTheRest() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        runner.exitStatus = nil
        let store = try store()
        store.assistantTimeout = .milliseconds(100)
        try await store.removeEverything(owners())
        #expect(credentials.stored.isEmpty)
    }

    @Test func withoutTheHelperNothingIsRun() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        runner.helperExists = false
        try await store().removeEverything(owners())
        #expect(runner.recordedArguments.isEmpty)
        #expect(credentials.stored.isEmpty)
    }

    /// DEBUG scenes and the tests' host only count.
    @Test func notLiveChangesNothing() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try fill()
        let store = try store(isLive: false)
        try await store.removeEverything(owners())
        #expect(store.removedEverything == 1)
        #expect(credentials.stored.count == 2)
        #expect(names(in: support).count == LocalDataStore.supportItems.count + 1)
        #expect(loginItem.isEnabled)
        #expect(config.token(of: .cursor) != nil)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    /// Even a live store never empties the tests' host's own settings.
    @Test func theHostsOwnSettingsAreSafe() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalDataStore(cachesDirectory: caches, supportDirectory: support, temporaryDirectory: temporary, isLive: true, clearResponses: {})
        try await store.removeEverything(owners())
        #expect(credentials.stored.count == 2)
    }
}
