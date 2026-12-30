//
//  LocalDataLeftovers.swift
//  Atlas
//

import Foundation

/// What "Remove All Keys and Data…" can't take away, for its confirmation
/// to say where it is: the sandbox doesn't let Atlas delete the helper
/// that starts Claude Code, nor write in the settings of an assistant it
/// has no access to.
struct LocalDataLeftovers: Hashable, Sendable {
    /// "~/Library/Application Scripts/com.lima.atlas/…"; nil when it was
    /// never installed.
    var helperPath: String?
    /// Assistants that still list Atlas: "Cursor".
    var assistants: [String] = []

    var isEmpty: Bool { helperPath == nil && assistants.isEmpty }

    /// Read before asking, while Atlas still knows who it paired with.
    @MainActor
    static func find(server: MCPServerController, connector: AssistantConnector, launcher: ClaudeCodeLauncher) -> LocalDataLeftovers {
        let helper = launcher.installedHelperURL
        var names: [String] = []
        for client in server.pairedClients {
            let removes = switch ConnectableAssistant(clientKind: client.kind) {
            case .claudeCode: helper != nil
            case let assistant?: connector.config.mayRemoveAtlas(from: assistant)
            case nil: false
            }
            if !removes, !names.contains(client.name) { names.append(client.name) }
        }
        return LocalDataLeftovers(helperPath: helper.map { ProjectFolderPath.abbreviated($0.path) }, assistants: names)
    }

    var helperText: String? {
        helperPath.map {
            String(
                localized: "macOS doesn’t let Atlas delete its Claude Code helper. Move it to the Trash yourself: \($0)",
                comment: "kind:confirmation · Remove All Keys and Data…, the helper script’s path"
            )
        }
    }

    var assistantsText: String? {
        guard !assistants.isEmpty else { return nil }
        let names = assistants.formatted(.list(type: .and))
        return String(
            localized: "Atlas can’t write in the settings of \(names). Remove Atlas there; its access stops working now.",
            comment: "kind:confirmation · Remove All Keys and Data…, names of assistants"
        )
    }
}
