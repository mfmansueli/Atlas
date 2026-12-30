//
//  LocalDataOwners.swift
//  Atlas
//

import Foundation

/// Who holds what "Remove All Keys and Data…" takes away. Handed in, so a
/// test empties fakes and never the person's own keys.
@MainActor
struct LocalDataOwners {
    var session: AppSession
    var translation: TranslationPreferences
    var server: MCPServerController
    var keyAssistant: KeyAssistantController
    /// Every other secret: the AI providers' keys, the paired assistants'
    /// tokens, and the App Review demo accounts' passwords.
    var secrets: any SecretStore
    var connector: AssistantConnector
    var launcher: ClaudeCodeLauncher
    var loginItem: LoginItem?
}
