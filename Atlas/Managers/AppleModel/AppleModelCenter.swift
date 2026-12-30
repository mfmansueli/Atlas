//
//  AppleModelCenter.swift
//  Atlas
//

import AppKit
import Observation

/// "Apple, on this Mac" (README-DS §27.1): whether Apple's model can write
/// here, whether the person chose it to write their suggestions, and what
/// it also does beside an assistant or an API key. Everything is off until
/// the person chooses it. Only the on-device model is used: what it reads
/// never leaves this Mac.
@MainActor
@Observable
final class AppleModelCenter {
    static let shared = makeShared()

    @ObservationIgnored let model: any AppleTextModel
    @ObservationIgnored private let defaults: UserDefaults?
    /// Read again when the person comes back from System Settings.
    private var checks = 0
    @ObservationIgnored private var observer: (any NSObjectProtocol)?

    /// Chosen as who writes the suggestions, instead of an assistant or an
    /// API key.
    var isChosen: Bool {
        didSet { defaults?.set(isChosen, forKey: Key.isChosen) }
    }

    /// "Also use Apple's model for" review replies.
    var alsoWritesReplies: Bool {
        didSet { defaults?.set(alsoWritesReplies, forKey: Key.alsoWritesReplies) }
    }

    /// "Also use Apple's model for" summaries of reviews.
    var alsoWritesSummaries: Bool {
        didSet { defaults?.set(alsoWritesSummaries, forKey: Key.alsoWritesSummaries) }
    }

    /// nil `defaults` keeps the choice in memory (DEBUG scenes, tests).
    init(model: any AppleTextModel, defaults: UserDefaults? = nil) {
        self.model = model
        self.defaults = defaults
        isChosen = defaults?.bool(forKey: Key.isChosen) ?? false
        alsoWritesReplies = defaults?.bool(forKey: Key.alsoWritesReplies) ?? false
        alsoWritesSummaries = defaults?.bool(forKey: Key.alsoWritesSummaries) ?? false
    }

    var state: AppleModelState {
        _ = checks
        return model.state
    }

    // MARK: - What it's asked for

    /// Asked to write replies to reviews, ready or not.
    var wantsReplies: Bool { isChosen || alsoWritesReplies }

    /// Asked to say what people write about, ready or not.
    var wantsSummaries: Bool { isChosen || alsoWritesSummaries }

    var writesReplies: Bool { wantsReplies && state == .ready }

    var writesSummaries: Bool { wantsSummaries && state == .ready }

    /// Replies are wanted, and macOS is still preparing the model: they say
    /// "Waiting for Apple's model".
    var isWaitingForReplies: Bool { wantsReplies && state == .gettingReady }

    var isWaitingForSummaries: Bool { wantsSummaries && state == .gettingReady }

    /// Whether it writes in the language of a review; one whose language
    /// can't be told gets a reply in the app's own.
    func writes(in code: String) -> Bool {
        model.writes(in: code.isEmpty ? ReviewLanguage.appLanguageCode : code)
    }

    // MARK: - Watching

    /// Reads the state again when Atlas comes to the front: Apple
    /// Intelligence is turned on in System Settings.
    func watch() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkAgain() }
        }
    }

    func checkAgain() {
        checks += 1
    }

    /// System Settings → Apple Intelligence & Siri.
    static func openSystemSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.Siri-Settings.extension") else { return }
        NSWorkspace.shared.open(url)
    }

    private static func makeShared() -> AppleModelCenter {
        #if DEBUG
        if let id = DebugScene.requestedID { return AppleModelDebugScenes.center(for: id) }
        if UnitTestHost.isRunning { return AppleModelCenter(model: DebugAppleTextModel(state: .unsupported)) }
        #endif
        let center = AppleModelCenter(model: LiveAppleTextModel(), defaults: .standard)
        center.watch()
        return center
    }

    private enum Key {
        static let isChosen = "appleModelIsChosen"
        static let alsoWritesReplies = "appleModelWritesReplies"
        static let alsoWritesSummaries = "appleModelWritesSummaries"
    }
}
