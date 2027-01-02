//
//  SheetParentHeightReader.swift
//  Atlas
//

import AppKit
import SwiftUI

/// Reports the height of the window a sheet is attached to, and again
/// whenever that window is resized, so the sheet never grows taller than it.
struct SheetParentHeightReader: NSViewRepresentable {
    @Binding var height: CGFloat?

    /// The window the person is working in, before the sheet opens: the
    /// key window, or the one it's a sheet of.
    @MainActor
    static func currentWindowHeight() -> CGFloat? {
        guard let window = NSApp.keyWindow else { return nil }
        return (window.sheetParent ?? window).frame.height
    }

    /// How wide the main window under the sheets is, when one opens.
    @MainActor
    static func currentWindowWidth() -> CGFloat? {
        var window = NSApp.keyWindow
        while let parent = window?.sheetParent { window = parent }
        return window?.frame.width
    }

    func makeNSView(context _: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = report
        return view
    }

    func updateNSView(_ view: ReaderView, context _: Context) {
        view.onChange = report
    }

    private func report(_ value: CGFloat) {
        if height != value { height = value }
    }

    /// Follows its window's sheet parent.
    final class ReaderView: NSView {
        var onChange: ((CGFloat) -> Void)?
        private var observer: NSObjectProtocol?

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            stopFollowing()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard window != nil else { return }
            follow()
            // The sheet may be attached a moment after its view is in it.
            if window?.sheetParent == nil {
                DispatchQueue.main.async { [weak self] in self?.follow() }
            }
        }

        private func follow() {
            guard observer == nil, let parent = window?.sheetParent else { return }
            onChange?(parent.frame.height)
            observer = NotificationCenter.default.addObserver(
                forName: NSWindow.didResizeNotification, object: parent, queue: .main
            ) { [weak self, weak parent] _ in
                MainActor.assumeIsolated {
                    guard let parent else { return }
                    self?.onChange?(parent.frame.height)
                }
            }
        }

        private func stopFollowing() {
            if let observer { NotificationCenter.default.removeObserver(observer) }
            observer = nil
        }
    }
}
