//
//  LocalDataLeftoversTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the confirmation says can't be removed, and where it is.
@MainActor
@Suite("Removal leftovers")
struct LocalDataLeftoversTests {
    private let clock = TestClock()
    private let config = InMemoryAssistantConfig()
    private let runner = FakeUnixScriptRunner()
    private let server: MCPServerController
    private let connector: AssistantConnector
    private let launcher: ClaudeCodeLauncher

    init() {
        server = MCPTestFixtures.controller(server: FakeLocalHTTPServer(), clock: clock)
        connector = AssistantConnector(config: config, apps: PretendAssistantApps(installed: [.cursor]), folders: AssistantProjectFolders(defaults: nil))
        launcher = ClaudeCodeTestFixtures.launcher(assistants: server, runner: runner, clock: clock)
    }

    private func leftovers() -> LocalDataLeftovers {
        .find(server: server, connector: connector, launcher: launcher)
    }

    @Test func theHelperStaysWithItsPlace() throws {
        let found = leftovers()
        #expect(found.helperPath?.hasSuffix("Application Scripts/com.lima.atlas/Start Claude Code.zsh") == true)
        #expect(try #require(found.helperText).contains("Application Scripts/com.lima.atlas"))
        #expect(found.assistantsText == nil)
    }

    @Test func withNothingInstalledNothingStays() {
        runner.helperExists = false
        #expect(leftovers().isEmpty)
    }

    @Test func anAssistantAtlasCantWriteInIsNamed() throws {
        MCPTestFixtures.pair(.cursor, in: server, at: clock.now)
        #expect(leftovers().assistants == ["Cursor"])
        #expect(try #require(leftovers().assistantsText).contains("Cursor"))
        // Atlas wrote its settings, so it can take itself out.
        try config.addAtlas(to: .cursor, token: "token", bridgePath: "/atlas-mcp")
        #expect(leftovers().assistants.isEmpty)
    }

    /// Claude Code is asked through the helper: without it, it stays.
    @Test func claudeCodeStaysWithoutTheHelper() {
        MCPTestFixtures.pair(.claudeCode, in: server, at: clock.now)
        #expect(leftovers().assistants.isEmpty)
        runner.helperExists = false
        #expect(leftovers().assistants == [MCPClientKind.claudeCode.title])
    }
}
