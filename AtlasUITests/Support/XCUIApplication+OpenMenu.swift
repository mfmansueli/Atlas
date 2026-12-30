//
//  XCUIApplication+OpenMenu.swift
//  AtlasUITests
//

import XCTest

extension XCUIApplication {
    /// An item of the menu that's open, by its title. The menu bar can have
    /// one with the same title, closed and without a size.
    func openMenuItem(_ title: String, timeout: TimeInterval = 5) -> XCUIElement? {
        let items = menuItems.matching(NSPredicate(format: "title == %@", title))
        let deadline = Date.now.addingTimeInterval(timeout)
        repeat {
            if let item = items.allElementsBoundByIndex.first(where: { $0.frame.width > 0 }) { return item }
            _ = XCTWaiter().wait(for: [XCTestExpectation(description: "The menu opens")], timeout: 0.3)
        } while Date.now < deadline
        return nil
    }
}
