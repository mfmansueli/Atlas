//
//  SuggestionWriterSection.swift
//  Atlas
//

import SwiftUI

/// Settings → AI Assistants → "Where suggestions come from" (README-DS
/// §27.1): the same three rows as the first run. Someone who had chosen
/// Atlas's built-in checks finds none chosen and a line saying so: nothing
/// starts writing for them until they choose.
struct SuggestionWriterSection: View {
    @Environment(MCPServerController.self) private var server
    @Environment(TranslationPreferences.self) private var translation
    @Environment(\.aiProviderKeyChecker) private var aiProviderKeyChecker
    let apple: AppleModelCenter

    static let identifier = "settings.source"

    var body: some View {
        let current = SuggestionWriter.current(translation: translation, apple: apple)
        Section {
            SuggestionWriterRow(
                writer: .assistant, isSelected: current == .assistant, badge: isConnected ? String(localized: "Connected") : nil,
                badgeTrails: true, identifier: Self.identifier
            ) {
                choose(.assistant)
            } trailing: {
                EmptyView()
            } content: {
                EmptyView()
            }
            SuggestionWriterRow(writer: .apiKey, isSelected: current == .apiKey, badgeTrails: true, identifier: Self.identifier) {
                choose(.apiKey)
            } trailing: {
                EmptyView()
            } content: {
                if current == .apiKey {
                    AIProviderKeyControls(keyStatus: AIProviderKeyStatusModel(checker: aiProviderKeyChecker))
                }
            }
            AppleWriterRow(state: apple.state, isSelected: current == .apple, isInSettings: true, identifier: Self.identifier) {
                choose(.apple)
            }
        } header: {
            Text("Where suggestions come from")
        } footer: {
            if let footer = Self.footer(for: current) {
                Text(footer)
                    .atlasTextStyle(.footnote)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("settings.source.note")
            }
        }
    }

    static func footer(for writer: SuggestionWriter?) -> String? {
        switch writer {
        case .assistant, .apiKey: nil
        case .apple: SuggestionWriter.appleLimits
        case nil:
            String(
                localized: "Nobody writes suggestions yet. Atlas’s own checks still run, on this Mac.",
                comment: "kind:description · Settings → AI Assistants, none of the three chosen"
            )
        }
    }

    private var isConnected: Bool { server.assistantStatus.isConnected }

    private func choose(_ writer: SuggestionWriter) {
        writer.choose(translation: translation, apple: apple)
    }
}
