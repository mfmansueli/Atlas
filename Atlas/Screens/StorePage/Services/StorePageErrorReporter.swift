//
//  StorePageErrorReporter.swift
//  Atlas
//

import Foundation

/// The message the Store Page and Screenshots show when a load failed. The
/// page is the only place that says it: the workspace banner is for what a
/// push stopped on.
enum StorePageErrorReporter {
    static func message(for error: any Error) -> String {
        AppleErrorCopy(String(localized: "This section didn’t load.", comment: "kind:error"), error: error).text
    }
}
