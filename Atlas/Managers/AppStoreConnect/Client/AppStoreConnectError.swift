//
//  AppStoreConnectError.swift
//  Atlas
//

import Foundation

/// What can go wrong talking to App Store Connect, with the message the UI
/// shows. HTTP failures carry the first error's `code` and the `detail` of
/// every error Apple sent back, if any, each followed by the reasons in its
/// associated errors, on a "Details:" line after Atlas's sentence.
enum AppStoreConnectError: LocalizedError, Equatable {
    /// The `.p8` contents aren't a P-256 private key.
    case invalidPrivateKey
    /// 401: wrong issuer ID / key ID pair, a revoked key, or a bad signature.
    case unauthorized
    /// 403: the key's role can't do this (`needs`: which ones can), or an
    /// agreement isn't signed (`isAgreementRefusal`).
    case forbidden(code: String? = nil, detail: String?, needs: AppleRoleNeed? = nil)
    case notFound(code: String? = nil, detail: String?)
    /// 429: the hourly request quota is used up.
    case rateLimited
    /// 409 or 422: Apple refused the value, with its error code, e.g.
    /// `ENTITY_ERROR.RELATIONSHIP.INVALID`, and the fields it points at.
    case rejected(statusCode: Int, code: String?, detail: String?, fields: [String] = [])
    /// Anything else, e.g. 500 with `UNEXPECTED_ERROR`.
    case server(statusCode: Int, code: String? = nil, detail: String?, fields: [String] = [])
    /// Not an HTTP response at all.
    case invalidResponse
    /// A 2xx response whose body isn't what the endpoint documents.
    case unexpectedPayload

    /// `needs` words a 403: the roles that can make this request.
    init(statusCode: Int, body: Data, needs: AppleRoleNeed? = nil) {
        let errors = (try? JSONDecoder().decode(AppStoreConnectErrorResponse.self, from: body))?.errors ?? []
        let code = errors.first?.code
        let detail = Self.detail(of: errors)
        let fields = Self.fields(of: errors)
        switch statusCode {
        case 401: self = .unauthorized
        case 403: self = .forbidden(code: code, detail: detail, needs: needs)
        case 404: self = .notFound(code: code, detail: detail)
        case 409, 422: self = .rejected(statusCode: statusCode, code: code, detail: detail, fields: fields)
        case 429: self = .rateLimited
        default: self = .server(statusCode: statusCode, code: code, detail: detail, fields: fields)
        }
    }

    var errorDescription: String? {
        switch self {
        case .invalidPrivateKey:
            String(localized: "Can't read this private key. Choose the AuthKey .p8 file from App Store Connect.")
        case .unauthorized:
            String(localized: "App Store Connect rejected this key. Check the Issuer ID, Key ID, and that it isn't revoked.")
        case let .forbidden(code, detail, _):
            Self.message(AppleErrorCopy.appStoreConnectStep(for: self), detail: code == nil && detail == nil ? nil : pushFailureText)
        case let .notFound(_, detail):
            Self.message(String(localized: "App Store Connect couldn't find that resource. Refresh and try again."), detail: detail)
        case .rateLimited:
            String(localized: "App Store Connect's hourly request limit was reached. Try again in a few minutes.")
        case let .rejected(statusCode, code, detail, _):
            Self.message(String(localized: "App Store Connect refused the change (\(code ?? String(statusCode)))."), detail: detail)
        case let .server(statusCode, _, detail, _) where statusCode >= 500:
            Self.message(String(localized: "App Store Connect had a problem (\(statusCode)). Try again in a minute."), detail: detail)
        case let .server(statusCode, _, detail, _):
            Self.message(String(localized: "App Store Connect refused the request (\(statusCode))."), detail: detail)
        case .invalidResponse:
            String(localized: "App Store Connect sent an answer Atlas can’t read. Try again.")
        case .unexpectedPayload:
            String(localized: "App Store Connect sent an unexpected answer. Try again later.")
        }
    }

    /// A 5xx, e.g. 500 `UNEXPECTED_ERROR`: Apple's server failed, and the
    /// write may still have been made. A 4xx in `.server` (400
    /// `PARAMETER_ERROR`) was refused outright.
    var isServerFailure: Bool {
        guard case let .server(statusCode, _, _, _) = self else { return false }
        return statusCode >= 500
    }

    /// Apple's code and detail as the push progress list shows them:
    /// "ENTITY_ERROR.RELATIONSHIP.INVALID — The price point is not available…".
    var pushFailureText: String {
        switch self {
        case let .rejected(statusCode, code, detail, _):
            [code ?? String(localized: "HTTP \(statusCode)", comment: "kind:error"), detail].compactMap(\.self).joined(separator: " — ")
        case let .server(statusCode, code, detail, _):
            [code ?? String(localized: "HTTP \(statusCode)", comment: "kind:error"), detail].compactMap(\.self).joined(separator: " — ")
        case let .forbidden(code, detail, _):
            [code ?? String(localized: "HTTP \(403)", comment: "kind:error"), detail].compactMap(\.self).joined(separator: " — ")
        case let .notFound(code, detail):
            [code ?? String(localized: "HTTP \(404)", comment: "kind:error"), detail].compactMap(\.self).joined(separator: " — ")
        default:
            errorDescription ?? ""
        }
    }

    /// How many errors, and how many reasons under one, are listed; the
    /// rest are counted.
    static let reasonsShown = 6

    /// The words of every error in the answer: the first one's, then each
    /// other on its own line after its code, "ENTITY_ERROR.ATTRIBUTE.REQUIRED —
    /// You must provide a value for the attribute 'notes'". (The first one's
    /// code is the error's own.)
    static func detail(of errors: [AppStoreConnectErrorItem]) -> String? {
        guard let first = errors.first else { return nil }
        var lines = [detail(of: first)].compactMap(\.self)
        func line(_ item: AppStoreConnectErrorItem) -> String {
            [item.code, detail(of: item)].compactMap(\.self).joined(separator: " — ")
        }
        var others: [String] = []
        for other in errors.dropFirst().map(line) where !other.isEmpty && other != line(first) && !others.contains(other) {
            others.append(other)
        }
        lines += others.prefix(reasonsShown)
        if others.count > reasonsShown { lines.append(String(localized: "and \(others.count - reasonsShown) more")) }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    /// The fields every error points at, each once: "contactPhone", "notes".
    static func fields(of errors: [AppStoreConnectErrorItem]) -> [String] {
        var fields: [String] = []
        for field in errors.flatMap(\.fields) where !fields.contains(field) {
            fields.append(field)
        }
        return fields
    }

    /// Apple's detail, then each reason it gives in `associatedErrors`, one
    /// per line, as Apple words it: "You must provide a value for the
    /// attribute 'copyright' with this request".
    static func detail(of item: AppStoreConnectErrorItem?) -> String? {
        guard let item else { return nil }
        var reasons: [String] = []
        for reason in item.associatedErrors.compactMap(Self.reason) where !reasons.contains(reason) && reason != item.text {
            reasons.append(reason)
        }
        guard !reasons.isEmpty else { return item.text }
        var lines = reasons.prefix(reasonsShown).map { "• \($0)" }
        if reasons.count > reasonsShown { lines.append(String(localized: "and \(reasons.count - reasonsShown) more")) }
        return ([item.text].compactMap(\.self) + lines).joined(separator: "\n")
    }

    /// An associated error's words, naming the In-App Event it's about
    /// ("… (In-App Event 6740000000)"): a review submission's events are
    /// refused one by one, and the person needs to know which.
    static func reason(_ item: AppStoreConnectErrorItem) -> String? {
        guard let text = item.text else { return nil }
        if let id = item.reviewItemID { return "\(text) (\(reviewItemMarker)\(id))" }
        guard let eventID = item.eventID else { return text }
        return "\(text) (\(eventMarker)\(eventID))"
    }

    /// Whether a refusal's reasons name `id`, an event's or another
    /// review item's.
    static func names(_ id: String, in message: String) -> Bool {
        message.contains("(\(eventMarker)\(id))") || message.contains("(\(reviewItemMarker)\(id))")
    }

    /// What precedes another review item's id in a reason.
    static let reviewItemMarker = String(localized: "review item ", comment: "kind:error · before an id, inside Apple’s reasons")

    /// What precedes an event's id in a reason: "In-App Event ".
    static let eventMarker = String(localized: "In-App Event ", comment: "kind:error")

    /// The error template: Atlas's sentence, then Apple's own words on a
    /// "Details:" line, never run into the sentence.
    private static func message(_ summary: String, detail: String?) -> String {
        AppleErrorCopy(summary: summary, details: detail).text
    }
}
