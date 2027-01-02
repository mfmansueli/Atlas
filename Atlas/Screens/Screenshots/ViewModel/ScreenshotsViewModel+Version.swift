//
//  ScreenshotsViewModel+Version.swift
//  Atlas
//

import Foundation

// The version the screenshots go with, as every page reads it
// (`StoreVersionStore`): the sentence at the top, whether the set in view
// can change, and what waits while Apple has it. Mac screenshots go on the
// macOS version and Apple Vision Pro's on the visionOS one.
extension ScreenshotsViewModel {
    /// The versions of the platform that takes a device's screenshots; nil
    /// before they were read, and in previews without the app's versions.
    func versionContext(for display: ScreenshotDisplayType) -> StoreVersionContext? {
        let contexts = versions?.contexts(for: app.id) ?? []
        let own: String? = switch display {
        case .mac: ScreenshotsContext.macPlatform
        case .visionPro: ScreenshotsContext.visionPlatform
        default: nil
        }
        return contexts.first { $0.platform == own } ?? contexts.first
    }

    /// The versions of the device in view.
    var versionContext: StoreVersionContext? { versionContext(for: displayType) }

    /// A device's screenshots and App Previews can change now. Without the
    /// app's versions, what the section read says it.
    func canEditShots(on display: ScreenshotDisplayType) -> Bool {
        versionContext(for: display)?.canEditScreenshots ?? (context.lockedVersion == nil)
    }

    /// The device in view's can: Accept, Make…, Manage, Add and the empty
    /// slot show only then.
    var canEditShots: Bool { canEditShots(on: displayType) }

    /// Where the screenshots of the device in view are. A next version App
    /// Store Connect has comes with a copy of the set people see, which
    /// changes there before anyone sees it. Without the app's versions, what
    /// the section read says it.
    var shotsPlace: ScreenshotsPlace {
        guard let context = versionContext else {
            if !canEditShots { return .sent }
            return context.version.isEditable ? .inVersion(context.version.versionString) : .onAppStore
        }
        if context.stage.isWithApple { return .sent }
        return context.next.apple.map { .inVersion($0.versionString) } ?? .onAppStore
    }

    /// The page shows what went to Apple with the version.
    var showsSentShots: Bool { shotsPlace == .sent }

    /// A language's screenshots on a device went to Apple: App Store Connect
    /// has a set of its own for it.
    func hasSentShots(_ items: [ScreenshotHandPageItem]) -> Bool {
        items.contains { $0.cell.live != nil }
    }

    /// The screenshots of the device in view made or changed here since the
    /// version went to Apple. They stay on this Mac, on their languages'
    /// pages, and go to Review & Push once a version can take them.
    var waitingShotCount: Int {
        guard showsSentShots else { return 0 }
        return pageLocales.reduce(0) { count, locale in
            count + handPageItems(locale: locale.code, displayType: displayType).count { $0.cell.state.isPending }
        }
    }

    /// Suggested captions, which go on the app's main version, can be
    /// accepted now.
    var canEditCaptions: Bool { canEditShots(on: context.family.mainDisplay) }

    /// The sentence at the top: which version this edits and which one
    /// people see, or what the page is while Apple has the version.
    var versionSentence: String {
        if pageKind == .headerAndSearch {
            return String(
                localized: "Header and search artwork can change without a new version.",
                comment: "kind:caption · Screenshots' sentence at the top, on Header and Search"
            )
        }
        guard canEditShots, let context = versionContext, let live = context.liveNumber else { return ScreenshotsTopModel.sentence }
        return String(
            localized: "You’re editing \(context.nextNumber). People see \(live) until it’s out.",
            comment: "kind:caption · Screenshots' sentence at the top: the next version, then the one on the App Store"
        )
    }

    /// The suggestions held back until the version can change again: every
    /// caption, file, deletion and order an assistant sent.
    var waitingSuggestionCount: Int {
        guard let document else { return 0 }
        let captions = canEditCaptions ? 0 : document.openProposedCaptions.count
        let files = (document.handProposals ?? []).count { $0.isWaiting && !canEditShots(on: $0.displayType) }
        let arrangements = (document.handArrangements ?? []).count { $0.isWaiting && !canEditShots(on: $0.displayType) }
        return captions + files + arrangements
    }

    // MARK: - Starting the next version

    /// The first change to a live app's screenshots starts the next version
    /// on this Mac, as on the Store Page. Nothing is asked of App Store
    /// Connect; the images go up once it has the version. Returns the
    /// platform it started, nil when there was a next version already.
    @discardableResult
    func startNextVersion(for display: ScreenshotDisplayType) -> String? {
        guard let versions, let context = versionContext(for: display), !context.isNextStarted else { return nil }
        versions.startNextVersion(for: app.id, platform: context.platform)
        return context.platform
    }

    /// The same for every device with screenshots that wait for a push.
    func startNextVersionsForPendingShots() -> [String] {
        let shown = matrix.cells.values.filter(\.state.isPending) + matrix.handRows.values.joined().filter(\.state.isPending)
        let displays = Set(shown.map(\.key.displayType))
        return displays.compactMap(startNextVersion).sorted()
    }

    /// Undo: the document as it was, without the next versions the change
    /// started.
    func undo(to document: ScreenshotsDocument, started: [String]) async {
        await commit(document)
        undoNextVersions(started: started)
    }

    /// Undo of the change that started them: nothing was written for them
    /// since, so they go too.
    func undoNextVersions(started platforms: [String]) {
        guard let versions else { return }
        for platform in platforms {
            guard let draft = versions.queue.draft(for: app.id, platform: platform), !draft.isRequested,
                  versions.queue.changes(waitingFor: draft).isEmpty else { continue }
            versions.discardNextVersion(for: app.id, platform: platform)
        }
    }
}
