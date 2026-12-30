//
//  AppStoreConnectError+Refusal.swift
//  Atlas
//

import Foundation

extension AppStoreConnectError {
    /// Apple read the request and said no to it (409, 422 or another 4xx),
    /// so a different one may still go: not a rate limit, a key problem, an
    /// outage or a timeout, which stop a push as any request.
    var isRefusal: Bool {
        switch self {
        case .rejected: true
        case let .server(statusCode, _, _, _): (400..<500).contains(statusCode)
        default: false
        }
    }
}
