//
//  WindowVisibilityReader.swift
//  Atlas
//

import SwiftUI

/// Tells whether any of the window this view is in can be seen: false
/// when it's minimised, hidden, on another Space or covered by other
/// windows (`NSWindow.occlusionState`). For animations that should stop
/// drawing when nobody can see them.
struct WindowVisibilityReader: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context _: Context) -> WindowVisibilityView {
        let view = WindowVisibilityView()
        view.onChange = { visible in isVisible = visible }
        return view
    }

    func updateNSView(_ view: WindowVisibilityView, context _: Context) {
        view.onChange = { visible in isVisible = visible }
    }
}
