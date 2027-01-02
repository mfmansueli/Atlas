//
//  AppStoreConnectRequestLog.swift
//  Atlas
//

#if DEBUG
import Foundation
import os

/// DEBUG: every request in the Mac's log, with how long Apple took and the
/// section that asked, to see what opening an app costs:
/// `log show --predicate 'category == "Requests"' --info --debug`.
enum AppStoreConnectRequestLog {
    private static let logger = Logger(subsystem: "com.lima.atlas", category: "Requests")

    /// `sharing`: the client would have taken an answer another section
    /// just read, and there was none.
    static func note(_ request: URLRequest, status: Int, section: AppWorkspaceSection?, sharing: Bool, since start: ContinuousClock.Instant) {
        let milliseconds = Int((ContinuousClock.now - start) / .milliseconds(1))
        let method = request.httpMethod ?? "GET"
        let path = request.url?.path() ?? ""
        let asked = section.map(String.init(describing:)) ?? "-"
        logger.info("\(method, privacy: .public) \(path, privacy: .public) \(status) \(milliseconds) ms \(asked, privacy: .public) \(sharing ? "sharing" : "asking", privacy: .public)")
    }

    /// What was kept is forgotten: after a write, Refresh or another key.
    static func noteForgotten() {
        logger.info("forgotten")
    }
}
#endif
