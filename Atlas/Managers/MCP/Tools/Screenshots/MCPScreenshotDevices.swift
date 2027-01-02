//
//  MCPScreenshotDevices.swift
//  Atlas
//

import Foundation

/// The devices an app's screenshots can be for, as the screenshot and
/// Autopilot tools offer them: what the app runs on (`AppScreenshotFamily`)
/// and, for an iOS app, the devices Atlas has screenshots of already. An
/// assistant that names another gets a refusal with these.
@MainActor
struct MCPScreenshotDevices {
    let app: StoreApp
    let document: ScreenshotsDocument?
    /// What the app runs on; nil when App Store Connect couldn't be read:
    /// nothing is turned away then.
    let context: ScreenshotsContext?
    private let storePage: any StorePageServices

    /// From the versions a page or a tool read already, else from App Store
    /// Connect.
    static func load(for app: StoreApp, document: ScreenshotsDocument?, in workspace: MCPWorkspace) async -> MCPScreenshotDevices {
        let storePage = workspace.services.storePage
        var versions = workspace.versions?.versions(for: app.id) ?? []
        if versions.isEmpty, let content = try? await storePage.content(for: app, versionID: nil) {
            workspace.versions?.note(content, for: app.id)
            versions = content.versions
        }
        var context = ScreenshotsContext.reading(versions)
        // An app only for Apple Watch has an iOS version like any other: its
        // build says so. With iPhone captures there's nothing to ask.
        if context?.family == .iOS, document?.captures.hasCaptures(on: .iPhone) != true {
            await context?.readWatchApp { try await storePage.hasWatchApp(for: app, versionID: $0) }
            await context?.readWatchOnly { try await storePage.isWatchOnly(for: app, versionID: $0) }
        }
        return MCPScreenshotDevices(app: app, document: document, context: context, storePage: storePage)
    }

    static func load(for draft: MCPScreenshotsDraft, in workspace: MCPWorkspace) async -> MCPScreenshotDevices {
        await load(for: draft.app, document: draft.document, in: workspace)
    }

    // MARK: - What the app runs on

    var family: AppScreenshotFamily { context?.family ?? .iOS }

    /// The device its set is made for first: iPhone in an iOS app.
    var mainDisplay: ScreenshotDisplayType { family.mainDisplay }

    /// Whether the app's screenshots can be for `display`. An iOS app's
    /// watch app may be in a build that wasn't sent yet, so Apple Watch is
    /// never turned away there.
    func mayTake(_ display: ScreenshotDisplayType) -> Bool {
        guard let context else { return ScreenshotDisplayType.studio.contains(display) }
        if context.mayTake(display) { return true }
        return family == .iOS && (display == .watch || isKept(display))
    }

    /// The devices the app has, Apple Watch once the version's build has a
    /// watch app; nil when App Store Connect couldn't be read.
    func listed() async -> [ScreenshotDisplayType]? {
        guard var context else { return nil }
        if context.family == .iOS {
            await context.readWatchApp { try await storePage.hasWatchApp(for: app, versionID: $0) }
        }
        let known = context
        return ScreenshotDisplayType.studio.filter { known.mayTake($0) || (known.family == .iOS && isKept($0)) }
    }

    /// Why the app's screenshots can't be for `display`, with the devices
    /// they can be for; nil when they can.
    func refusal(for display: ScreenshotDisplayType) async -> String? {
        guard !mayTake(display) else { return nil }
        let names = await (listed() ?? []).map(\.mcpValue).formatted(.list(type: .or))
        return String(
            localized: "\(app.name) isn’t on \(display.title). Its screenshots can be for \(names).",
            comment: "kind:error · an assistant named a device the app isn't on; then the devices it is on, as the tools name them"
        )
    }

    /// Atlas has captures, files or screens for it, e.g. Mac's of an iPad
    /// app made for Mac.
    private func isKept(_ display: ScreenshotDisplayType) -> Bool {
        guard let document else { return false }
        return document.captures.hasCaptures(on: display) || document.screens(on: display)?.isEmpty == false
            || document.handSets?.contains { $0.displayType == display } == true
    }

    // MARK: - The set's devices

    /// The devices whose screenshots the template tools work on: iPhone,
    /// iPhone Duo, iPad and Mac, or the one device of an app that has no
    /// other.
    var drawn: [ScreenshotDisplayType] {
        guard context != nil else { return rendered }
        let taken = ScreenshotDisplayType.studio.filter(mayTake)
        let set = taken.filter { !$0.hasOwnScreens }
        return set.isEmpty ? taken : set
    }

    /// The devices a caption must fit on: in an iOS app, Mac once it has
    /// captures. None in an app only for Apple Watch.
    var captioned: [ScreenshotDisplayType] {
        family == .iOS ? rendered : drawn.filter(\.hasCaptions)
    }

    private var rendered: [ScreenshotDisplayType] { document?.renderedDisplays ?? ScreenshotDisplayType.standard }

    /// One of `drawn` as the assistant named it; the main one when it named
    /// none.
    func drawnDisplay(_ value: String?) throws -> ScreenshotDisplayType {
        guard let value else { return mainDisplay }
        let display = ScreenshotDisplayType(mcpValue: value)
        // Unread, any device of a set may be the app's.
        if let display, drawn.contains(display) || (context == nil && display.isRendered) { return display }
        let names = drawn.map { "“\($0.mcpValue)”" }.formatted(.list(type: .or))
        throw MCPToolError.invalidArgument(name: "displayType", expected: names)
    }

    /// How many screenshots a set has on `display`: the template's slots, or
    /// the device's own screens in an app that isn't on iPhone.
    func slotCount(on display: ScreenshotDisplayType) -> Int {
        guard family != .iOS, let screens = document?.screens(on: display), !screens.isEmpty else { return document?.slotCount ?? 0 }
        return screens.count
    }
}
