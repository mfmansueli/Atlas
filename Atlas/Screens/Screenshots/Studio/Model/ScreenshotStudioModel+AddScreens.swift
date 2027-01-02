//
//  ScreenshotStudioModel+AddScreens.swift
//  Atlas
//

import AppKit
import Foundation

/// The plan's two ways to add a screen: "+ Add a Screen…" by hand, and
/// Suggest Screens, which asks the assistant and shows what it suggests.
/// Both work for the set's screens (`.iPhone` here, whatever devices take
/// them: iPhone and iPad, a Mac app's Mac) and for Apple Watch's own.
extension ScreenshotStudioModel {
    /// Apple's 10 screenshots per device are planned for the set.
    var plansMaximumScreens: Bool { plansMaximumScreens(on: .iPhone) }

    /// Apple's 10 screenshots are planned on `display`.
    func plansMaximumScreens(on display: ScreenshotDisplayType) -> Bool {
        (run?.plan.screenRoom(on: display) ?? AutopilotCenter.maximumScreens) <= 0
    }

    /// What the person asks the set's Suggest Screens for.
    var screenAsk: String {
        get { screenAsk(on: .iPhone) }
        set { setScreenAsk(newValue, on: .iPhone) }
    }

    func screenAsk(on display: ScreenshotDisplayType) -> String {
        screenAsks[display] ?? ""
    }

    func setScreenAsk(_ ask: String, on display: ScreenshotDisplayType) {
        screenAsks[display] = ask
    }

    // MARK: - Add a Screen

    func openScreenForm(on display: ScreenshotDisplayType = .iPhone) {
        showsPlanScreens = true
        screenDraft = AutopilotScreenDraft(displayType: display)
        autopilot?.closeScreenSuggestions(appID: app.id)
    }

    func addDraftScreen() {
        guard let draft = screenDraft, draft.canAdd, !plansMaximumScreens(on: draft.displayType) else { return }
        updatePlan { plan in
            plan.appendScreen(draft.screen(id: plan.newScreenID(named: draft.name, on: draft.displayType)), on: draft.displayType)
        }
        screenDraft = nil
    }

    // MARK: - Suggest Screens

    /// Asks the assistant for `display`'s screens; Atlas starts
    /// Claude Code for it, or copies the prompt to paste.
    func suggestScreens(on display: ScreenshotDisplayType = .iPhone) {
        guard let autopilot, !plansMaximumScreens(on: display) else { return }
        showsPlanScreens = true
        screenDraft = nil
        didCopySuggestPrompt = false
        let ask = screenAsk(on: display)
        autopilot.requestScreenSuggestions(appID: app.id, ask: ask, on: display)
        let prompt = AutopilotPrompt.suggestScreens(appName: app.name, appID: app.id, ask: ask, on: display)
        guard let launcher, launcher.canStart else {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(prompt, forType: .string)
            didCopySuggestPrompt = true
            return
        }
        Task { _ = await launcher.start(.autopilot, appID: app.id, appName: app.name, prompt: prompt) }
    }

    func cancelSuggestions() {
        autopilot?.cancelScreenSuggestions(appID: app.id)
        didCopySuggestPrompt = false
    }

    func addSuggestedScreen(_ id: String) {
        autopilot?.addSuggestedScreen(id, appID: app.id)
    }

    func dismissSuggestedScreen(_ id: String) {
        autopilot?.dismissScreenSuggestion(id, appID: app.id)
    }

    func closeSuggestions() {
        autopilot?.closeScreenSuggestions(appID: app.id)
    }

    // MARK: - Texts

    /// "Claude Code is reading LumenUITests, the 1.4 commits and the live
    /// screenshots…"; for Apple Watch, the watch app's.
    func suggestBusyText(client: String, on display: ScreenshotDisplayType = .iPhone) -> String {
        let version = screenshots.context.version.versionString
        if display == .watch {
            return String(localized: "\(client) is reading the watch app, its UI tests, the \(version) commits and the current watch screenshots…", comment: "kind:progress-step · Suggest Screens")
        }
        return String(localized: "\(client) is reading \(uiTestsName), the \(version) commits and the current screenshots…", comment: "kind:progress-step · Suggest Screens")
    }

    /// "Screens Lumen’s set is missing", "Apple Watch screens Lumen is
    /// missing", "For “one that shows the streak”".
    ///
    /// Sent outside Suggest Screens: "Screens Claude Code suggested for
    /// Lumen’s set", "Apple Watch screens Claude Code suggested".
    func suggestionsTitle(_ suggestions: AutopilotScreenSuggestions) -> String {
        if let ask = suggestions.ask { return String(localized: "For “\(ask)”") }
        if suggestions.id != nil {
            return suggestions.device == .watch
                ? String(localized: "Apple Watch screens \(suggestions.client) suggested")
                : String(localized: "Screens \(suggestions.client) suggested for \(app.name)’s set")
        }
        return suggestions.device == .watch
            ? String(localized: "Apple Watch screens \(app.name) is missing")
            : String(localized: "Screens \(app.name)’s set is missing")
    }

    /// Under the set's buttons: where new screens go, or Apple's limit.
    var addScreensNote: String { addScreensNote(on: .iPhone) }

    /// Under `display`'s buttons: where new screens go, or Apple's limit.
    func addScreensNote(on display: ScreenshotDisplayType) -> String {
        guard !plansMaximumScreens(on: display) else {
            return String(localized: "Apple allows 10 screenshots per device. Remove one to add another.")
        }
        let count = run?.plan.screens(on: display).count ?? 0
        if display == .watch {
            return String(localized: "New screens go after screen \(count) on Apple Watch. No captions to translate.")
        }
        if let device = setDeviceWithoutIPhone {
            return String(
                localized: "Adds screens after screen \(count) on \(device). Review their translations in Localize and check.",
                comment: "kind:description · under Add a Screen… in the plan of an app that isn't on iPhone; \"on Mac\""
            )
        }
        return String(localized: "Adds screens after screen \(count) on iPhone and iPad. Review their translations in Localize and check.")
    }

    /// "Mac", "Apple Vision Pro": what the set's screens are captured on
    /// when the plan has no iPhone; nil when it does.
    var setDeviceWithoutIPhone: String? {
        guard let plan = run?.plan, !plan.displayTypes.contains(.iPhone), plan.takesSetScreens(plan.mainDisplay) else { return nil }
        return plan.mainDisplay.shortTitle
    }

    /// "UI tests" folder or file the assistant adds worked-out steps to:
    /// "LumenUITests".
    var uiTestsName: String {
        run?.plan.writtenFrom.map { ($0 as NSString).pathComponents.first ?? $0 } ?? String(localized: "the UI tests")
    }

    /// Where the assistant adds the steps it works out for `display`'s new
    /// screen: the set's UI tests, or the watch app's.
    func uiTestsName(on display: ScreenshotDisplayType) -> String {
        display == .watch ? String(localized: "the watch app’s UI tests") : uiTestsName
    }
}
