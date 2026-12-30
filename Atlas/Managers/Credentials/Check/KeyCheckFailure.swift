//
//  KeyCheckFailure.swift
//  Atlas
//

import Foundation

/// Why a key check failed, in the words Connect and Settings → Account
/// show: Apple rejected the key, its role is too low, the Mac is offline,
/// or something else with its own message.
enum KeyCheckFailure: Equatable, Sendable {
    /// 401: wrong key ID for the `.p8`, a revoked key, or a wrong issuer ID.
    case rejected
    /// 403: the role can't manage apps.
    case roleTooLow
    /// Nothing reached Apple.
    case offline
    case other(String)

    init(_ error: any Error) {
        switch error {
        case AppStoreConnectError.unauthorized: self = .rejected
        case let error as AppStoreConnectError where error.isRoleRefusal: self = .roleTooLow
        case let error as URLError where Self.offlineCodes.contains(error.code): self = .offline
        // What to do, then Apple's or the system's own words under Details.
        default: self = .other(AppleErrorCopy(summary: AppleErrorCopy.nextStep(for: error) ?? "", details: AppleErrorCopy.details(for: error)).text)
        }
    }

    var title: String {
        switch self {
        case .rejected: String(localized: "App Store Connect rejected this key (401).")
        case .roleTooLow: String(localized: "This key’s role can’t manage apps (403).")
        case .offline: String(localized: "You’re offline.")
        case .other: String(localized: "The key couldn’t be checked.")
        }
    }

    /// What to do about it, which depends on the kind of key.
    func message(for kind: AppStoreConnectKeyKind = .team) -> String {
        switch (self, kind) {
        case (.rejected, .team): String(localized: "Check the Key ID matches the .p8 file and the key isn’t revoked.")
        case (.rejected, .individual):
            String(localized: "Check it’s your own key, not a team key, and that it isn’t revoked.", comment: "kind:error")
        case (.roleTooLow, .team): String(localized: "Create a Team Key with the Admin or App Manager role, then connect again.")
        case (.roleTooLow, .individual):
            String(localized: "Your key does what you can do there. Ask an Admin to give you access to the apps.", comment: "kind:error")
        case (.offline, _): String(localized: "Nothing was sent. Connect again when this Mac is back online.")
        case let (.other(message), _): message
        }
    }

    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut, .dnsLookupFailed,
        .dataNotAllowed, .internationalRoamingOff,
    ]
}
