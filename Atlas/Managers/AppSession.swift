//
//  AppSession.swift
//  Atlas
//

import Foundation
import Observation

/// The saved App Store Connect keys and the one in use, shared by the main
/// window and the Settings window. `RootView` shows the connect screen while
/// no key is saved and the app library of `credentials` once one is.
@MainActor
@Observable
final class AppSession {
    /// Every saved key, oldest first.
    private(set) var keys: [AppStoreConnectCredentials] = []
    /// The key the main window uses.
    private(set) var currentKeyID: String?
    /// Set when the saved keys couldn't be read at launch; the connect screen
    /// shows it so the person knows why they're asked again.
    private(set) var loadErrorMessage: String?
    /// The last check of each key (Connect or "Test Connection"), by key ID.
    private(set) var checks: [String: KeyAccessCheck] = [:]
    /// The team's name as App Store Connect's certificates give it, by key
    /// ID: what the account switcher shows until the person names the key.
    private(set) var teamNames: [String: String] = [:]
    /// A key that was just connected: the main window shows "Loading your
    /// apps…" until its library and summaries have loaded once.
    private(set) var firstSyncKeyID: String?
    /// Whether that key replaced one already saved (same key ID), so
    /// cancelling its sync keeps it.
    private(set) var firstSyncReplacedKey = false
    /// "Add Another Key…" from the app menu or the account switcher shows
    /// the connect form in a sheet over the main window.
    var isAddingKey = false
    /// "Add a Team Key…" (README-DS §27.4): the sheet opens on this kind of
    /// key; nil opens it on the last one used.
    var addingKeyKind: AppStoreConnectKeyKind?
    /// The first run's key is saved but its next steps still show (what an
    /// own key can't do, who writes suggestions): the main window waits.
    private(set) var isSettingUp = false

    private let store: any CredentialsStore
    private let defaults: UserDefaults?
    /// What the sections read with these keys, forgotten when one is
    /// added, replaced, removed or switched to.
    private let reads: AppStoreConnectReads

    /// `defaults` remembers the key in use and the checks; nil keeps them in
    /// memory (DEBUG scenes, tests).
    init(store: any CredentialsStore, defaults: UserDefaults? = nil, reads: AppStoreConnectReads = .shared) {
        self.store = store
        self.defaults = defaults
        self.reads = reads
        do {
            keys = try store.loadAll()
        } catch {
            loadErrorMessage = AppleErrorCopy(String(localized: "Your keys couldn’t be read from the Keychain.", comment: "kind:error"), error: error).text
        }
        if let data = defaults?.data(forKey: Key.checks),
           let saved = try? JSONDecoder().decode([String: KeyAccessCheck].self, from: data)
        {
            checks = saved.filter { id, _ in keys.contains { $0.keyID == id } }
        }
        if let saved = defaults?.dictionary(forKey: Key.teamNames) as? [String: String] {
            teamNames = saved.filter { id, _ in keys.contains { $0.keyID == id } }
        }
        let savedID = defaults?.string(forKey: Key.currentKeyID)
        currentKeyID = keys.contains { $0.keyID == savedID } ? savedID : keys.first?.keyID
    }

    // MARK: - Reading

    /// The key in use, or nil to show the connect screen.
    var credentials: AppStoreConnectCredentials? {
        keys.first { $0.keyID == currentKeyID }
    }

    /// The key in use as the account switcher shows it.
    var account: TeamAccount? { credentials.map(account(for:)) }

    /// Every saved key, for the account switcher.
    var accounts: [TeamAccount] { keys.map(account(for:)) }

    /// A key named the way the person named it, else the way App Store
    /// Connect names its team, else "App Store Connect team".
    func account(for credentials: AppStoreConnectCredentials) -> TeamAccount {
        let name = credentials.teamName ?? teamNames[credentials.keyID]
        return TeamAccount(
            id: credentials.keyID,
            name: name ?? String(localized: "App Store Connect team"),
            role: credentials.kind.accountTitle,
            isNamed: name != nil,
            keyKind: credentials.kind
        )
    }

    // MARK: - Changing

    /// Saves an already-checked key (replacing a saved key with the same key
    /// ID), switches to it and starts its first sync. With `continuesSetup`
    /// the main window waits for `finishSetup()`.
    func connect(_ credentials: AppStoreConnectCredentials, check: KeyAccessCheck? = nil, continuesSetup: Bool = false) throws {
        var credentials = credentials
        if credentials.teamName == nil {
            credentials.teamName = keys.first { $0.keyID == credentials.keyID }?.teamName
        }
        try store.save(credentials)
        let replaced = keys.firstIndex(where: { $0.keyID == credentials.keyID })
        if let replaced {
            keys[replaced] = credentials
        } else {
            keys.append(credentials)
        }
        firstSyncReplacedKey = replaced != nil
        loadErrorMessage = nil
        isAddingKey = false
        if let check { record(check, for: credentials.keyID) }
        isSettingUp = continuesSetup
        firstSyncKeyID = credentials.keyID
        setCurrentKeyID(credentials.keyID)
    }

    /// "Add Another Key…" while a key is in use: saves an already-checked
    /// key (replacing one with the same key ID) and its team's name, but
    /// stays on the key in use until the person switches.
    func add(_ credentials: AppStoreConnectCredentials, check: KeyAccessCheck) throws {
        var credentials = credentials
        if credentials.teamName == nil {
            credentials.teamName = keys.first { $0.keyID == credentials.keyID }?.teamName
        }
        try store.save(credentials)
        if let replaced = keys.firstIndex(where: { $0.keyID == credentials.keyID }) {
            keys[replaced] = credentials
        } else {
            keys.append(credentials)
        }
        reads.forget()
        loadErrorMessage = nil
        record(check, for: credentials.keyID)
        if let teamName = check.teamName { recordTeamName(teamName, for: credentials.keyID) }
        if currentKeyID == nil { setCurrentKeyID(credentials.keyID) }
    }

    /// Switches the main window to another saved key.
    func select(keyID: String) {
        guard keyID != currentKeyID, keys.contains(where: { $0.keyID == keyID }) else { return }
        setCurrentKeyID(keyID)
    }

    /// Deletes a key from the Keychain. Removing the key in use switches to
    /// the oldest remaining one, or back to the connect screen.
    func remove(keyID: String) throws {
        try store.delete(keyID: keyID)
        keys.removeAll { $0.keyID == keyID }
        reads.forget()
        checks[keyID] = nil
        saveChecks()
        if teamNames.removeValue(forKey: keyID) != nil { saveTeamNames() }
        if firstSyncKeyID == keyID {
            firstSyncKeyID = nil
            firstSyncReplacedKey = false
        }
        if currentKeyID == keyID { setCurrentKeyID(keys.first?.keyID) }
    }

    /// The person's name for a key wins over App Store Connect's. An empty
    /// name goes back to that one, or to the default without it.
    func rename(keyID: String, to name: String) throws {
        guard let index = keys.firstIndex(where: { $0.keyID == keyID }) else { return }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var credentials = keys[index]
        credentials.teamName = name.isEmpty ? nil : name
        try store.save(credentials)
        keys[index] = credentials
    }

    /// Remembers the team's name App Store Connect gave for a saved key.
    func recordTeamName(_ name: String, for keyID: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, teamNames[keyID] != name, keys.contains(where: { $0.keyID == keyID }) else { return }
        teamNames[keyID] = name
        saveTeamNames()
    }

    func record(_ check: KeyAccessCheck, for keyID: String) {
        checks[keyID] = check
        saveChecks()
    }

    /// The first run's last step is done: the main window opens and reads
    /// the apps.
    func finishSetup() {
        isSettingUp = false
    }

    /// "Add a Team Key…": the sheet, on the key an Admin makes.
    func addTeamKey() {
        addingKeyKind = .team
        isAddingKey = true
    }

    /// The main window calls this once the new key's library has loaded.
    func finishFirstSync() {
        firstSyncKeyID = nil
        firstSyncReplacedKey = false
    }

    /// Cancel on "Reading your apps…": a key that was new is forgotten
    /// again (the last one goes back to Welcome); one that replaced a
    /// saved key stays, its library shown as it loads.
    func cancelFirstSync() throws {
        isSettingUp = false
        guard let keyID = firstSyncKeyID else { return }
        if firstSyncReplacedKey {
            finishFirstSync()
        } else {
            try remove(keyID: keyID)
        }
    }

    private func setCurrentKeyID(_ keyID: String?) {
        currentKeyID = keyID
        reads.forget()
        defaults?.set(keyID, forKey: Key.currentKeyID)
    }

    private func saveChecks() {
        guard let defaults, let data = try? JSONEncoder().encode(checks) else { return }
        defaults.set(data, forKey: Key.checks)
    }

    private func saveTeamNames() {
        defaults?.set(teamNames, forKey: Key.teamNames)
    }

    private enum Key {
        static let currentKeyID = "currentKeyID"
        static let checks = "keyAccessChecks"
        static let teamNames = "teamNamesFromAppStoreConnect"
    }
}
