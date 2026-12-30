//
//  SampleSession.swift
//  Atlas
//

import Foundation
import Observation

/// Whether the Sample App shows in the main window (README-DS §29): opened
/// from Welcome, Connect, Settings or Help, left without asking, and kept
/// as it was. Only one of it exists. With a real account it covers the
/// window and gives it back; without one it's reopened at launch.
@MainActor
@Observable
final class SampleSession {
    /// The sample that shows; nil while it's closed.
    private(set) var workspace: SampleWorkspace?
    /// Connect Your Account… covers the sample until the key is saved, or
    /// Back returns to it.
    private(set) var isConnecting = false

    @ObservationIgnored private let folder: SampleFolder
    @ObservationIgnored private let defaults: UserDefaults?
    /// The sample as it was left, so coming back finds the same page.
    @ObservationIgnored private var left: SampleWorkspace?
    /// Before Start Over, for its Undo.
    @ObservationIgnored private var previous: SampleWorkspace?
    /// Puts back the sample's part of the stores every window shares.
    @ObservationIgnored private var restoresShared: (@MainActor () -> Void)?
    /// Each account's window while the sample covers it, by key ID.
    @ObservationIgnored private var windows: [String: MainWindowState] = [:]

    private static let openKey = "sampleAppIsOpen"

    init(folder: SampleFolder = .live, defaults: UserDefaults? = nil) {
        self.folder = folder
        self.defaults = defaults
        folder.forgetPrevious()
    }

    var isOpen: Bool { workspace != nil }
    /// The sample fills the window: it's open and Connect isn't over it.
    var isShown: Bool { isOpen && !isConnecting }

    // MARK: - Opening and leaving

    /// At launch: without an account, the sample opens again if it was open.
    func restore(hasAccount: Bool) {
        guard !hasAccount, defaults?.bool(forKey: Self.openKey) == true else { return }
        open()
    }

    func open() {
        guard workspace == nil else { return }
        isConnecting = false
        let kept = left.flatMap { Calendar.gmtGregorian.isDateInToday($0.ledger.record.day) ? $0 : nil }
        if kept != nil { SampleStage.open(on: .now) }
        workspace = kept ?? SampleWorkspace(folder: folder)
        left = nil
        defaults?.set(true, forKey: Self.openKey)
    }

    /// Leaves without asking: everything changed in the sample is kept.
    func close() {
        guard let workspace else { return }
        left = workspace
        self.workspace = nil
        isConnecting = false
        SampleStage.close()
        defaults?.set(false, forKey: Self.openKey)
    }

    // MARK: - Connecting

    func connectAccount() {
        isConnecting = isOpen
    }

    func backToSample() {
        isConnecting = false
    }

    // MARK: - Start Over

    /// Lumen Journal as it started, right away; the toast's Undo brings
    /// back what was changed.
    func startOver() {
        guard let old = workspace ?? left else {
            folder.setAside()
            return
        }
        folder.setAside()
        restoresShared = SampleSharedStores.clear()
        previous = old
        guard isOpen else {
            left = nil
            return
        }
        let fresh = SampleWorkspace(folder: folder, section: old.window.content?.navigator.section ?? .overview)
        workspace = fresh
        var toast = WorkspaceToast(message: ToastMessage(text: SampleText.startedOver, canUndo: true))
        toast.undoesStartOver = true
        fresh.greeting = toast
    }

    func undoStartOver() {
        guard let previous else { return }
        folder.bringBack()
        restoresShared?()
        restoresShared = nil
        if isOpen { workspace = previous } else { left = previous }
        self.previous = nil
    }

    // MARK: - The window under it

    /// What `keyID`'s window showed, kept while the sample covers it.
    func window(for keyID: String) -> MainWindowState {
        if let window = windows[keyID] { return window }
        let window = MainWindowState()
        windows[keyID] = window
        return window
    }

    /// Keys that are gone, or read again from the start, leave nothing.
    func forgetWindow(for keyID: String) {
        windows[keyID] = nil
    }

    /// "Back to Habitat", or the team's name before an app was opened.
    func backTitle(account: TeamAccount?) -> String? {
        guard let account else { return nil }
        return String(localized: "Back to \(windows[account.id]?.appName ?? account.name)", comment: "kind:button")
    }
}
