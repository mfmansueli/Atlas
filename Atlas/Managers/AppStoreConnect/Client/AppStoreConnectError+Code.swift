//
//  AppStoreConnectError+Code.swift
//  Atlas
//

import Foundation

/// Apple's error codes grow from the left, one level per dot, and new
/// levels can come at any time: "Examine the error code using prefix
/// matching rather than exact string comparison" ("Parsing the Error
/// Response Code"). Every comparison with one goes through here.
extension AppStoreConnectError {
    /// Whether `code` is `prefix` or a level under it:
    /// `STATE_ERROR.ENTITY_STATE_INVALID` is a `STATE_ERROR`,
    /// `STATE_ERRORS` isn't.
    static func code(_ code: String?, isUnder prefix: String) -> Bool {
        guard let code else { return false }
        return code == prefix || code.hasPrefix(prefix + ".")
    }

    /// Apple's code, when the refusal had one.
    var code: String? {
        switch self {
        case let .forbidden(code, _, _), let .notFound(code, _), let .rejected(_, code, _, _), let .server(_, code, _, _): code
        case .invalidPrivateKey, .unauthorized, .rateLimited, .invalidResponse, .unexpectedPayload: nil
        }
    }

    /// 409 `ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE`: what a `POST` would
    /// create is there already, e.g. a localization for that locale.
    var isDuplicate: Bool {
        isRejected && Self.code(code, isUnder: "ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE")
    }

    /// 409 `ENTITY_ERROR.ATTRIBUTE.INVALID.UNMODIFIABLE`, e.g. a pre-4.4.1
    /// write of a subscription group's texts, which live in versions now.
    var isUnmodifiable: Bool {
        isRejected && Self.code(code, isUnder: "ENTITY_ERROR.ATTRIBUTE.INVALID.UNMODIFIABLE")
    }

    /// 409 `STATE_ERROR`, e.g. "Screenshot Set Already Exists!".
    var isStateError: Bool {
        isRejected && Self.code(code, isUnder: "STATE_ERROR")
    }

    /// Refused for the state the resource is in, not for the value: a
    /// `STATE_ERROR` (or one under it), or something that can't be
    /// modified now.
    var isStateRefusal: Bool {
        isStateError || (isRejected && (code?.contains("UNMODIFIABLE") == true || code?.contains("INVALID_STATE") == true))
    }

    /// 400 `PARAMETER_ERROR`, e.g. `PARAMETER_ERROR.INVALID`: Apple refused
    /// a query parameter, not the account or the app.
    var isParameterError: Bool {
        guard case .server(400, _, _, _) = self else { return false }
        return Self.code(code, isUnder: "PARAMETER_ERROR")
    }

    /// 403 for an agreement that isn't signed or has run out, which no role
    /// changes: `FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED`. Apple's
    /// documentation doesn't list the code, so any 403 that names an
    /// agreement counts.
    var isAgreementRefusal: Bool {
        guard case .forbidden = self else { return false }
        return code?.contains("AGREEMENT") == true
    }

    /// 403 for what the key may do, as far as Apple's code says.
    var isRoleRefusal: Bool {
        guard case .forbidden = self else { return false }
        return !isAgreementRefusal
    }

    /// The same, in a failure kept as text ("FORBIDDEN_ERROR — …", or an
    /// error template with that under Details).
    static func isRoleRefusal(inText text: String) -> Bool {
        text.contains(/\b(FORBIDDEN|HTTP 403\b)/) && !text.contains(/\bFORBIDDEN[A-Z_.]*AGREEMENT/)
    }
}
