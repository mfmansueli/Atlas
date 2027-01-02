//
//  ChartBalloonDebugReveal.swift
//  Atlas
//

#if DEBUG
import AppKit
import SwiftUI

/// Scrolls its page to the chart it's behind, once the page is laid out:
/// most charts sit under the window's fold.
struct ChartBalloonDebugReveal: NSViewRepresentable {
    func makeNSView(context _: Context) -> NSView {
        let view = NSView()
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            // Half a chart more on each side, for its title and its legend.
            view.scrollToVisible(view.bounds.insetBy(dx: 0, dy: -view.bounds.height / 2))
        }
        return view
    }

    func updateNSView(_: NSView, context _: Context) {}
}
#endif
