//
//  MCPPageTests+Page.swift
//  Atlas
//

import Foundation

extension MCPPageTests {
    /// Where the tools read the page test's page (board 122): the page now,
    /// its build's icons and the test's versions. Nil with services that
    /// have none. Tests swap it.
    typealias PageProvider = @MainActor (MCPWorkspace) -> (any PageTestServices)?

    static func pageServices(in workspace: MCPWorkspace) -> (any PageTestServices)? {
        (workspace.services.screenshots as? any PageTestProviding)?.pageTests
    }
}
