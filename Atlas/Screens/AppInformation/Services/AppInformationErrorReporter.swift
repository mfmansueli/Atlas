//
//  AppInformationErrorReporter.swift
//  Atlas
//

import Foundation

/// What App Information shows when a load failed. The page is the only place
/// that says it: the workspace banner is for what a push stopped on.
enum AppInformationErrorReporter {
    static func message(for error: any Error) -> String {
        AppleErrorCopy(String(localized: "App information didn’t load.", comment: "kind:error"), error: error).text
    }

    /// The line under "Couldn't load accessibility declarations.": the
    /// status, Apple's code or detail, and the request, e.g. "500 ·
    /// UNEXPECTED_ERROR · GET /v1/apps/…/accessibilityDeclarations".
    static func requestLine(for error: any Error, request: String) -> String {
        var parts: [String] = []
        if let error = error as? AppStoreConnectError {
            switch error {
            case let .rejected(statusCode, code, detail, _): parts += [String(statusCode), code ?? detail].compactMap(\.self)
            case let .server(statusCode, code, detail, _): parts += [String(statusCode), code ?? detail].compactMap(\.self)
            case let .forbidden(code, detail, _): parts += ["403", code ?? detail].compactMap(\.self)
            case let .notFound(code, detail): parts += ["404", code ?? detail].compactMap(\.self)
            case .unauthorized: parts.append("401")
            case .rateLimited: parts.append("429")
            case .invalidPrivateKey, .invalidResponse, .unexpectedPayload: parts.append(error.errorDescription ?? "")
            }
        } else if let details = AppleErrorCopy.details(for: error) {
            parts.append(details)
        }
        return (parts + ["GET \(request)"]).joined(separator: " · ")
    }
}
