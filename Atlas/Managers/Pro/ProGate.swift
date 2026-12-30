//
//  ProGate.swift
//  Atlas
//

import Foundation
import Observation

/// What every gated button goes through: with Pro, the action runs; in
/// Free, the paywall opens saying what was blocked, and its continue button
/// runs the action once Pro is bought.
@MainActor
@Observable
final class ProGate {
    let entitlements: Entitlements
    /// The paywall while it's open.
    var paywall: PaywallModel?

    @ObservationIgnored private let defaults: UserDefaults?

    /// Free's one app: the one picked on “Which app is yours to manage on
    /// Free?”, or with a single app the first opened. Kept, so it's the
    /// same app at the next launch.
    private(set) var freeAppID: String? {
        didSet { defaults?.set(freeAppID, forKey: Self.freeAppKey) }
    }

    static let freeAppKey = "pro.freeAppID"

    /// The free app's name, for Settings → Atlas Pro.
    private(set) var freeAppName: String? {
        didSet { defaults?.set(freeAppName, forKey: Self.freeAppNameKey) }
    }

    static let freeAppNameKey = "pro.freeAppName"

    /// When the person last picked the free app on “Which app is yours to
    /// manage on Free?” (board 102); the next switch waits a month.
    private(set) var freeAppChosenAt: Date? {
        didSet { defaults?.set(freeAppChosenAt, forKey: Self.freeAppChosenAtKey) }
    }

    static let freeAppChosenAtKey = "pro.freeAppChosenAt"

    /// Switch App… in Settings asked for the choice again; the main window
    /// shows it.
    var isChoosingFreeApp = false

    init(entitlements: Entitlements, defaults: UserDefaults? = nil) {
        self.entitlements = entitlements
        self.defaults = defaults
        freeAppID = defaults?.string(forKey: Self.freeAppKey)
        freeAppName = defaults?.string(forKey: Self.freeAppNameKey)
        freeAppChosenAt = defaults?.object(forKey: Self.freeAppChosenAtKey) as? Date
    }

    // MARK: - Which app is Free's (board 102)

    /// Whether the main window asks which app is Free's before opening
    /// one: in Free, with more than one app and none picked yet, or when
    /// Settings asked to switch.
    func needsFreeAppChoice(appCount: Int) -> Bool {
        guard isFree, appCount > 1 else { return false }
        return freeAppID == nil || isChoosingFreeApp
    }

    /// Manage <app>: `appID` becomes Free's app, from now on.
    func chooseFreeApp(_ appID: String, name: String, now: Date = .now) {
        if appID != freeAppID { freeAppChosenAt = now }
        freeAppID = appID
        freeAppName = name
        isChoosingFreeApp = false
    }

    /// Free's app may be switched once a month.
    static let freeAppSwitchInterval = DateComponents(month: 1)

    /// When Switch App… is allowed again; nil when it is now.
    func nextFreeAppSwitch(now: Date = .now, calendar: Calendar = .current) -> Date? {
        guard let freeAppChosenAt, let next = calendar.date(byAdding: Self.freeAppSwitchInterval, to: freeAppChosenAt) else { return nil }
        return next > now ? next : nil
    }

    /// Switch App… in Settings: the choice again, when a month has passed.
    func requestFreeAppSwitch(now: Date = .now) {
        guard isFree, nextFreeAppSwitch(now: now) == nil else { return }
        isChoosingFreeApp = true
    }

    /// Whether `appID` may be opened: any app with Pro; in Free the first
    /// one opened, which becomes the free app.
    func mayOpen(appID: String) -> Bool {
        guard isFree else { return true }
        if freeAppID == nil { freeAppID = appID }
        return freeAppID == appID
    }

    var isFree: Bool { !entitlements.isPro }

    /// The person's own plan, for the Sample App's gate: everything runs
    /// there, and what Free doesn't have still says it's Pro's.
    var ownPlan: ProGate?

    /// Whether Pro's actions carry their mark: in Free, and in the Sample
    /// App until Pro is bought.
    var showsMarks: Bool { isFree || ownPlan?.isFree == true }

    /// Whether the gallery marks `starter` as Pro's.
    func marks(_ starter: TemplateStarter) -> Bool {
        showsMarks && !FreePlanLimits.includes(starter)
    }

    /// Whether `appID` needs Pro: in Free, every app but the free one once
    /// it's chosen. Only asks; `mayOpen` is what picks the free app.
    func isLocked(appID: String) -> Bool {
        guard isFree, let freeAppID else { return false }
        return freeAppID != appID
    }

    func require(_ context: PaywallContext, then action: @escaping () -> Void) {
        if let feature = context.feature, !entitlements.canUse(feature) {
            paywall = PaywallModel(context: context, entitlements: entitlements, onContinue: action)
        } else {
            action()
        }
    }

    /// `require` from the Settings window: its paywall opens there.
    func requireInSettings(_ context: PaywallContext, then action: @escaping () -> Void) {
        if let feature = context.feature, !entitlements.canUse(feature) {
            settingsPaywall = PaywallModel(context: context, entitlements: entitlements, onContinue: action)
        } else {
            action()
        }
    }

    // MARK: - Free's limits

    /// Whether another App Store Connect key may be added: any with Pro;
    /// in Free only while fewer than `Entitlements.freeAppLimit` are saved
    /// (the first key, or one put back after removing the old one).
    func mayAddAccount(accountCount: Int) -> Bool {
        !isFree || accountCount < Entitlements.freeAppLimit
    }

    /// Add Another Key…: the sheet, or in Free with a key saved already the
    /// paywall (on the Settings window `inSettings`), whose continue button
    /// opens the sheet once Pro is bought.
    func requireNewAccount(accountCount: Int, inSettings: Bool = false, then action: @escaping () -> Void) {
        if mayAddAccount(accountCount: accountCount) {
            action()
        } else if inSettings {
            requireInSettings(.secondAccount, then: action)
        } else {
            require(.secondAccount, then: action)
        }
    }

    /// Whether `starter` may be picked: any with Pro; in Free one of
    /// `FreePlanLimits.templates`, or the one already in use.
    func mayUse(_ starter: TemplateStarter, inUse: TemplateStarter? = nil) -> Bool {
        !isFree || FreePlanLimits.includes(starter) || starter == inUse
    }

    /// Whether the template editor may show `display`: any with Pro; in
    /// Free iPhone and iPad (`FreePlanLimits.displays`).
    func mayShow(_ display: ScreenshotDisplayType) -> Bool {
        !isFree || FreePlanLimits.includes(display)
    }

    /// The toolbar's Pro button: the plans, with no card.
    func showPlans() {
        paywall = PaywallModel(context: .menu, entitlements: entitlements)
    }

    /// The paywall Settings shows on its own window (See Atlas Pro… in
    /// Settings → Atlas Pro), so it isn't opened behind it on the main one.
    var settingsPaywall: PaywallModel?

    func showPlansInSettings() {
        settingsPaywall = PaywallModel(context: .menu, entitlements: entitlements)
    }

    /// The paywall's continue button: closes it, then finishes what the
    /// person started.
    func finish(_ model: PaywallModel, continues: Bool) {
        paywall = nil
        settingsPaywall = nil
        if continues, entitlements.isPro { model.onContinue?() }
    }
}

/// A view outside the main window (a preview, a DEBUG scene) has no gate:
/// there everything runs, as with Pro.
@MainActor
extension ProGate? {
    var isFree: Bool { self?.isFree ?? false }
    var showsMarks: Bool { self?.showsMarks ?? false }

    func marks(_ starter: TemplateStarter) -> Bool { self?.marks(starter) ?? false }

    func require(_ context: PaywallContext, then action: @escaping () -> Void) {
        if let self { self.require(context, then: action) } else { action() }
    }

    func requireInSettings(_ context: PaywallContext, then action: @escaping () -> Void) {
        if let self { self.requireInSettings(context, then: action) } else { action() }
    }

    func mayAddAccount(accountCount: Int) -> Bool {
        self?.mayAddAccount(accountCount: accountCount) ?? true
    }

    func requireNewAccount(accountCount: Int, inSettings: Bool = false, then action: @escaping () -> Void) {
        if let self { self.requireNewAccount(accountCount: accountCount, inSettings: inSettings, then: action) } else { action() }
    }

    func mayUse(_ starter: TemplateStarter, inUse: TemplateStarter? = nil) -> Bool {
        self?.mayUse(starter, inUse: inUse) ?? true
    }

    func mayShow(_ display: ScreenshotDisplayType) -> Bool {
        self?.mayShow(display) ?? true
    }
}
