//
//  WindowVisibilityView.swift
//  Atlas
//

import AppKit

/// `WindowVisibilityReader`'s view: follows its window's occlusion state
/// and reports each change, after the update that caused it.
final class WindowVisibilityView: NSView {
    var onChange: ((Bool) -> Void)?
    private var reported: Bool?

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        NotificationCenter.default.removeObserver(self, name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        if let newWindow {
            NotificationCenter.default.addObserver(
                self, selector: #selector(occlusionDidChange), name: NSWindow.didChangeOcclusionStateNotification, object: newWindow
            )
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        report()
    }

    /// Passes clicks through to what's under it.
    override func hitTest(_: NSPoint) -> NSView? {
        nil
    }

    @objc private func occlusionDidChange(_: Notification) {
        report()
    }

    private func report() {
        let visible = window?.occlusionState.contains(.visible) ?? false
        guard visible != reported else { return }
        reported = visible
        DispatchQueue.main.async { [weak self] in
            self?.onChange?(visible)
        }
    }
}
