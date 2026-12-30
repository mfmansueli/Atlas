//
//  PrivacySettingsPane.swift
//  Atlas
//

import SwiftUI

/// Settings → Privacy & Data (board 48): what leaves this Mac and where it
/// goes, with the privacy policy and support as links, and what Atlas keeps on it: the activity, what can be made again,
/// the "Don't ask again" choices, and removing every key and file, asked
/// in place (`PrivacyRemovalPanel`).
struct PrivacySettingsPane: View {
    @Environment(AppPreferences.self) private var preferences
    @Environment(AppSession.self) private var session
    @Environment(TranslationPreferences.self) private var translation
    @Environment(MCPServerController.self) private var server
    @Environment(KeyAssistantController.self) private var keyAssistant
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// Nil in previews.
    @Environment(LoginItem.self) private var loginItem: LoginItem?
    var data = LocalDataStore.shared
    @State private var cacheSize: Int64?
    @State private var isShowingActivity = false
    @State private var isConfirmingClear = false
    /// "Remove All Keys and Data…" asks in place, in the button's row.
    @State private var isConfirmingRemoval: Bool
    @State private var isRemoving = false

    init(data: LocalDataStore = .shared, confirmsRemoval: Bool? = nil) {
        self.data = data
        _isConfirmingRemoval = State(initialValue: confirmsRemoval ?? Self.startsConfirmingRemoval)
    }

    private static let removalID = "removal"

    private static var startsConfirmingRemoval: Bool {
        #if DEBUG
        return debugConfirmsRemoval
        #else
        return false
        #endif
    }

    #if DEBUG
    /// `set-privacy-remove` opens with the question asked in place.
    static var debugConfirmsRemoval = false
    /// What stays, in the same scene; nil finds it.
    static var debugLeftovers: LocalDataLeftovers?
    #endif

    var body: some View {
        ScrollViewReader { proxy in
            Form {
                SettingsPaneHeader(pane: .privacy)
                Section("What leaves this Mac") {
                    ForEach(PrivacyDestination.allCases) { destination($0) }
                    AppLinksRow(identifier: "settings.privacy.links")
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("settings.privacy.leaves")
                Section("Kept on this Mac") {
                    LabeledContent {
                        Button("Show…") { isShowingActivity = true }
                            .accessibilityIdentifier("settings.privacy.showActivity")
                    } label: {
                        SettingsRowLabel(title: "Activity", caption: Self.activityCaption)
                    }
                    LabeledContent {
                        Button("Clear…") { isConfirmingClear = true }
                            .disabled(cacheSize == 0)
                            .accessibilityIdentifier("settings.privacy.clear")
                    } label: {
                        SettingsRowLabel(title: "Rendered images and ratings", caption: cacheCaption)
                    }
                    LabeledContent {
                        Button("Reset", action: preferences.resetConfirmations)
                            .disabled(preferences.turnedOffConfirmations == 0)
                            .accessibilityIdentifier("settings.privacy.resetConfirmations")
                    } label: {
                        SettingsRowLabel(title: "“Don’t ask again” choices", caption: Self.confirmationsCaption(preferences.turnedOffConfirmations))
                    }
                }
                Section {
                    if isConfirmingRemoval {
                        PrivacyRemovalPanel(
                            leftovers: leftovers, isRemoving: isRemoving, onCancel: { isConfirmingRemoval = false }, onRemove: removeEverything
                        )
                        .id(Self.removalID)
                    } else {
                        HStack {
                            Spacer()
                            Button("Remove All Keys and Data…", role: .destructive) { isConfirmingRemoval = true }
                                .accessibilityIdentifier("settings.privacy.removeAll")
                            Spacer()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            // The question is longer than the button it takes the place of.
            .onChange(of: isConfirmingRemoval, initial: true) {
                if isConfirmingRemoval { proxy.scrollTo(Self.removalID, anchor: .bottom) }
            }
        }
        .task { cacheSize = await data.cacheSize() }
        .sheet(isPresented: $isShowingActivity) {
            PrivacyActivitySheet()
        }
        .confirmationDialog("Clear rendered images and ratings?", isPresented: $isConfirmingClear) {
            Button("Clear", role: .destructive) {
                data.clearCaches()
                cacheSize = 0
            }
        } message: {
            Text("Atlas makes them again when it needs them. Your drafts, captures and suggestions stay.")
        }
    }

    private var cacheCaption: String {
        guard let cacheSize else { return String(localized: "Measuring the cache…") }
        let size = ByteCountFormatter.string(fromByteCount: cacheSize, countStyle: .file)
        return String(localized: "\(size) · made again when needed.")
    }

    nonisolated static func confirmationsCaption(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "Every confirmation is on.")
        case 1: String(localized: "1 confirmation is turned off.")
        default: String(localized: "\(count) confirmations are turned off.")
        }
    }

    /// Pushes are kept; the assistants' calls only in memory, the newest
    /// `MCPServerController.logLimit`.
    static var activityCaption: String {
        String(
            localized: "Every push and campaign link from this Mac, and the assistants’ last \(MCPServerController.logLimit) calls since Atlas opened.",
            comment: "kind:description · Settings → Privacy & Data, Activity"
        )
    }

    private func destination(_ destination: PrivacyDestination) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(destination.title)
                .atlasTextStyle(.headline)
            Text(destination.detail)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("settings.privacy.leaves.\(destination.rawValue)")
    }

    private var leftovers: LocalDataLeftovers {
        #if DEBUG
        if let debugLeftovers = Self.debugLeftovers { return debugLeftovers }
        #endif
        return .find(server: server, connector: .shared, launcher: launcher)
    }

    private func removeEverything() {
        isRemoving = true
        Task {
            await data.removeEverything(LocalDataOwners(
                session: session, translation: translation, server: server, keyAssistant: keyAssistant, secrets: AtlasApp.secretStore,
                connector: .shared, launcher: launcher, loginItem: loginItem
            ))
            isRemoving = false
            guard data.isLive else { return }
            NSApp.terminate(nil)
        }
    }
}
