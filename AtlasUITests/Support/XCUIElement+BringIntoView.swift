//
//  XCUIElement+BringIntoView.swift
//  AtlasUITests
//

import XCTest

extension XCUIElement {
    /// Scrolls the page or table the element is in until it's clear of the
    /// toolbar, of a table's header and of the bar at the bottom: a click
    /// further down lands on the bar, or outside the window. Not the window
    /// itself, which doesn't scroll when asked to.
    func bringIntoView(in app: XCUIApplication) {
        guard exists else { return }
        let window = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 110)
        // The innermost: a table inside a page.
        let page = app.scrollViews.containing(.any, identifier: identifier).allElementsBoundByIndex
            .min { $0.frame.height < $1.frame.height }
        guard let page else { return }
        let clear = page.frame.insetBy(dx: 0, dy: 40).intersection(window)
        for _ in 0..<20 {
            guard exists, !clear.isNull, frame.midY < clear.minY || frame.midY > clear.maxY else { return }
            page.scroll(byDeltaX: 0, deltaY: frame.midY < clear.minY ? 160 : -160)
        }
    }
}
