//
//  OverviewProblem.swift
//  Atlas
//

import Foundation

/// The page's one banner: Apple didn't answer, and what's shown is from
/// earlier, or nothing could be read at all.
struct OverviewProblem: Equatable, Sendable {
    var title: String
    var message: String?
    var details: String?
    var kind: BannerKind

    /// `readAt`: when what's still on the page was read; nil when there's
    /// nothing from before.
    init(error: any Error, readAt: Date?, now: Date = .now) {
        let copy = AppleErrorCopy(
            String(localized: "The version didn’t load.", comment: "kind:error"), error: error
        )
        details = copy.details
        kind = Self.isOffline(error) ? .offline : .warning
        guard let readAt else {
            title = Self.lead(for: error)
            message = Self.step(for: error)
            return
        }
        title = Self.lead(for: error)
        message = String(
            localized: "This is from \(AnalyticsText.moment(readAt, now: now)).", comment: "kind:banner · Overview, after Apple didn’t answer; e.g. “This is from today at 14:32.”"
        )
    }

    /// What went wrong, as short as it goes; the raw message is in Details.
    private static func lead(for error: any Error) -> String {
        if isOffline(error) { return String(localized: "Atlas can’t reach Apple.", comment: "kind:banner · Overview") }
        switch error as? AppStoreConnectError {
        case .unauthorized, .invalidPrivateKey: return String(localized: "Apple refused this key.", comment: "kind:banner · Overview")
        case let refused? where refused.isAgreementRefusal: return String(localized: "Apple has an agreement to sign.", comment: "kind:banner · Overview")
        case .forbidden: return String(localized: "This key can’t read the version.", comment: "kind:banner · Overview")
        case .rateLimited: return String(localized: "Apple’s hourly limit was reached.", comment: "kind:banner · Overview")
        default: return String(localized: "Apple didn’t answer.", comment: "kind:banner · Overview")
        }
    }

    /// What to do about it, when nothing from before is on the page. The
    /// title already says what went wrong.
    private static func step(for error: any Error) -> String {
        if isOffline(error) { return String(localized: "Check your connection and try again.", comment: "kind:banner · Overview") }
        switch error as? AppStoreConnectError {
        case .unauthorized, .invalidPrivateKey:
            return String(localized: "Check it in Settings → Accounts.", comment: "kind:banner · Overview, a key Apple refused")
        case let refused? where refused.isAgreementRefusal:
            return String(localized: "The Account Holder signs it in App Store Connect → Business.", comment: "kind:banner · Overview")
        case .forbidden: return String(localized: "Use an Admin or App Manager key.", comment: "kind:banner · Overview")
        case .rateLimited: return String(localized: "Try again in a few minutes.", comment: "kind:banner · Overview")
        default: return String(localized: "Try again in a minute.", comment: "kind:error")
        }
    }

    private static func isOffline(_ error: any Error) -> Bool {
        (error as? URLError).map { AppleErrorCopy.offlineCodes.contains($0.code) } ?? false
    }
}
