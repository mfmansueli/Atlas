//
//  MenuBarController.swift
//  Atlas
//

import AppKit
import Observation
import SwiftUI

/// The Atlas icon in the menu bar (board 46): an `NSStatusItem` whose
/// template image follows `BackgroundWork.iconState` through
/// `MenuBarGlyphPlayer`. One timer at 30 fps swaps in the working loop's
/// frames (drawn once, ahead) and plays the moves between states; it runs
/// only while something moves and the icon can be seen, and never with
/// Reduce Motion or the setting off. Clicked, it opens `MenuBarMenuView`
/// in a panel underneath. It also shows the "Atlas is still running" note
/// there the first time the window closes.
@MainActor
final class MenuBarController {
    /// What the menu's lines do; the menu closes before each runs.
    var actions = MenuBarActions()

    private let work: BackgroundWork
    private let preferences: AppPreferences
    private let notifications = NotificationPreferences.shared
    private var statusItem: NSStatusItem?
    private var menuPanel: MenuBarPanel?
    private var notePanel: MenuBarPanel?
    private var frameTimer: Timer?
    private var refreshTimer: Timer?
    private var player = MenuBarGlyphPlayer()
    /// What the button shows now; nil before the first image.
    private var shownFrame: MenuBarGlyphFrame?
    private var shownLabel: String?
    /// Next up's count beside the glyph (board 97); nil before the first.
    private var shownNextUpCount: Int?
    /// The working loop's frames, drawn the first time something works.
    private var loopImages: [NSImage] = []
    private var observers: [any NSObjectProtocol] = []

    init(work: BackgroundWork, preferences: AppPreferences) {
        self.work = work
        self.preferences = preferences
    }

    func start() {
        update()
        observe()
        let center = NSWorkspace.shared.notificationCenter
        observers.append(center.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.update() }
        })
        // The icon hidden (a full-screen app, the menu bar hiding) stops the
        // timer; seen again, it goes on.
        observers.append(NotificationCenter.default.addObserver(
            forName: NSWindow.didChangeOcclusionStateNotification, object: nil, queue: .main
        ) { [weak self] note in
            let window = note.object as? NSWindow
            Task { @MainActor in
                guard let self, let window, window === self.statusItem?.button?.window else { return }
                self.updateTimer()
            }
        })
        // What depends on the clock alone (an Autopilot run going quiet).
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.update() }
        }
    }

    // MARK: - The icon

    private func observe() {
        withObservationTracking {
            _ = work.iconState
            _ = preferences.showsMenuBarIcon
            _ = preferences.animatesMenuBarIcon
            _ = notifications.showsMenuBarDot
            _ = notifications.showsDockCount
            _ = work.needs.count
            _ = work.nextUpCount
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.update()
                self?.observe()
            }
        }
    }

    private func update() {
        updateDockCount()
        guard preferences.showsMenuBarIcon else {
            removeStatusItem()
            return
        }
        let button = makeStatusItemIfNeeded()
        // Settings → Notifications → "Show a dot on the menu bar icon".
        let state = work.iconState == .needsYou && !notifications.showsMenuBarDot ? .idle : work.iconState
        let now = Self.clock
        if shownFrame == nil {
            // The icon appears as it is, without a move.
            player = MenuBarGlyphPlayer(state: state)
        }
        player.show(state, animated: Self.animates(preference: preferences.animatesMenuBarIcon), at: now)
        // Settings' dot switch covers Next up's dot and number too.
        let nextUpCount = notifications.showsMenuBarDot ? work.nextUpCount : 0
        showNextUp(nextUpCount, on: button)
        let label = nextUpCount > 0 ? MenuBarNextUpApp.accessibilityText(count: nextUpCount) : state.accessibilityLabel
        if label != shownLabel {
            shownLabel = label
            button.setAccessibilityLabel(label)
        }
        render(at: now, on: button)
        updateTimer()
    }

    /// The warn dot and the count after the glyph; the item widens for them.
    private func showNextUp(_ count: Int, on button: NSStatusBarButton) {
        guard count != shownNextUpCount else { return }
        shownNextUpCount = count
        button.attributedTitle = MenuBarNextUpBadge.title(count: count)
        button.imagePosition = count > 0 ? .imageLeading : .imageOnly
        statusItem?.length = count > 0 ? NSStatusItem.variableLength : NSStatusItem.squareLength
    }

    /// Whether the icon moves: the setting on and Reduce Motion off.
    static func animates(preference: Bool, reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) -> Bool {
        preference && !reduceMotion
    }

    private static var clock: TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }

    /// Settings → Notifications → "Show the count on the Dock icon": what
    /// needs you, not what's suggested.
    private func updateDockCount() {
        let count = MenuBarController.dockCount(needs: work.needs, showsCount: notifications.showsDockCount)
        NSApp.dockTile.badgeLabel = count.map(String.init)
    }

    static func dockCount(needs: [BackgroundNeed], showsCount: Bool) -> Int? {
        guard showsCount else { return nil }
        let count = needs.count { $0.needsYou }
        return count > 0 ? count : nil
    }

    /// Shows the player's frame for `now`, unless it's the one shown.
    private func render(at now: TimeInterval, on button: NSStatusBarButton) {
        let frame = player.frame(at: now)
        guard frame != shownFrame else { return }
        shownFrame = frame
        button.image = image(for: frame)
    }

    private func image(for frame: MenuBarGlyphFrame) -> NSImage {
        guard let index = frame.loopFrame else { return MenuBarGlyph.image(for: frame) }
        if loopImages.isEmpty {
            loopImages = MenuBarGlyph.loopImages()
        }
        return loopImages[index]
    }

    /// One timer, running only while the glyph moves and can be seen.
    private func updateTimer() {
        let isSeen = statusItem?.button?.window.map { $0.occlusionState.contains(.visible) } ?? false
        guard player.isMoving, isSeen else {
            stopFrames()
            return
        }
        guard frameTimer == nil else { return }
        let interval = 1 / AtlasMarkGeometry.MenuBar.Loop.framesPerSecond
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = interval / 10
        // .common, so it keeps playing while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        frameTimer = timer
    }

    private func tick() {
        guard let button = statusItem?.button else {
            stopFrames()
            return
        }
        render(at: Self.clock, on: button)
        if !player.isMoving {
            stopFrames()
        }
    }

    private func stopFrames() {
        frameTimer?.invalidate()
        frameTimer = nil
    }

    private func makeStatusItemIfNeeded() -> NSStatusBarButton {
        if let button = statusItem?.button { return button }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.behavior = .removalAllowed
        item.autosaveName = "Atlas"
        statusItem = item
        shownFrame = nil
        shownLabel = nil
        shownNextUpCount = nil
        let button = item.button!
        button.target = self
        button.action = #selector(statusItemClicked)
        button.setAccessibilityIdentifier("menuBar.statusItem")
        button.setAccessibilityRole(.menuButton)
        return button
    }

    private func removeStatusItem() {
        stopFrames()
        menuPanel?.close()
        notePanel?.close()
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
        shownFrame = nil
        shownLabel = nil
        shownNextUpCount = nil
    }

    // MARK: - The menu

    @objc private func statusItemClicked() {
        toggleMenu()
    }

    func toggleMenu() {
        if let menuPanel, menuPanel.isVisible {
            menuPanel.close()
            return
        }
        // The click that took the panel's focus away already closed it.
        if let closedAt = menuPanel?.closedAt, Date.now.timeIntervalSince(closedAt) < 0.3 { return }
        notePanel?.close()
        let anchor = anchor
        let menu = MenuBarLiveMenu(work: work, actions: closingActions, maxHeight: MenuBarPanel.room(below: anchor))
        let panel = MenuBarPanel(content: menu, cornerRadius: Radius.card)
        menuPanel = panel
        panel.show(below: anchor)
    }

    /// `actions`, each closing the menu first.
    private var closingActions: MenuBarActions {
        let actions = actions
        let close: @MainActor () -> Void = { [weak self] in self?.menuPanel?.close() }
        return MenuBarActions(
            openAtlas: { close(); actions.openAtlas() },
            open: { close(); actions.open($0) },
            checkNow: { close(); actions.checkNow() },
            setPaused: { close(); actions.setPaused($0) },
            setAutoReplyPaused: { close(); actions.setAutoReplyPaused($0) },
            openSettings: { close(); actions.openSettings() },
            quit: { close(); actions.quit() }
        )
    }

    // MARK: - The note

    /// "Atlas is still running", under the icon, until a button closes it.
    func showStillRunningNote(onQuitWhenClosed: @escaping @MainActor () -> Void, onDismiss: @escaping @MainActor () -> Void) {
        guard statusItem != nil else { return }
        menuPanel?.close()
        notePanel?.close()
        let close: @MainActor () -> Void = { [weak self] in self?.notePanel?.close() }
        let note = StillRunningNote(
            onQuitWhenClosed: { close(); onQuitWhenClosed() },
            onDismiss: { close(); onDismiss() }
        )
        let panel = MenuBarPanel(content: note, cornerRadius: Radius.popover)
        panel.closesWhenInactive = false
        notePanel = panel
        panel.show(below: anchor)
    }

    /// The icon's frame on screen; the top right corner without one.
    private var anchor: NSRect {
        if let frame = statusItem?.button?.window?.frame { return frame }
        let screen = NSScreen.main?.frame ?? .zero
        return NSRect(x: screen.maxX - 240, y: screen.maxY - 24, width: 24, height: 24)
    }
}
