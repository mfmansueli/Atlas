//
//  PushController+AtlasError.swift
//  Atlas
//

import Foundation

extension PushController {
    /// An error Atlas itself throws (a refusal, a page already made), whose
    /// description already says what happened and what to do. Any other
    /// error (the system's, a framework's) goes through `AppleErrorCopy`,
    /// so its own text is only ever shown as Details.
    nonisolated static func isAtlasError(_ error: any Error) -> Bool {
        String(reflecting: type(of: error)).hasPrefix("Atlas.")
    }

    /// A row's message for any error: Atlas's own errors as they are, any
    /// other, Apple's API refusing it among them, in Atlas's words with its
    /// own text and code after "Details:".
    nonisolated static func failureText(_ error: any Error) -> String {
        if let error = error as? AppStoreConnectError { return refusalText(error) }
        if isAtlasError(error) { return error.localizedDescription }
        return AppleErrorCopy(String(localized: "The change wasn’t sent.", comment: "kind:error"), error: error).text
    }

    /// App Store Connect's refusal of a change: "The change wasn’t sent.
    /// Apple refused the change. See Details.", then its code and words.
    nonisolated static func refusalText(_ error: AppStoreConnectError) -> String {
        AppleErrorCopy(String(localized: "The change wasn’t sent.", comment: "kind:error"), error: error).text
    }
}
