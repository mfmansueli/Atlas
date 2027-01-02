//
//  AppStoreConnectMinuteLimit.swift
//  Atlas
//

import Foundation

/// A 429 that passes soon, told from the hour's quota being gone by what
/// the answer itself says. `AppStoreConnectReadRetry` waits for it and asks
/// again; nothing else sees it.
///
/// Apple documents the hour's quota only ("Identifying Rate Limits"); app
/// information's answers also count a minute
/// (`AppStoreConnectMinuteCount`).
struct AppStoreConnectMinuteLimit: Error, Hashable {
    /// The longest `Retry-After` worth waiting for with a page open; a
    /// longer one isn't a minute's limit.
    static let longestWait: TimeInterval = 90

    /// How long Apple says to wait, when it does.
    var retryAfter: Duration?

    init(retryAfter: Duration? = nil) {
        self.retryAfter = retryAfter
    }

    /// Nil when waiting a moment wouldn't help: the hour's quota is gone,
    /// Apple asks for longer, or the answer says nothing.
    init?(_ response: HTTPURLResponse, at date: Date) {
        let header = AppStoreConnectRateLimitHeader(response.value(forHTTPHeaderField: AppStoreConnectRateLimitHeader.name))
        guard header.hourRemaining != 0 else { return nil }
        if let seconds = Self.retryAfter(response, at: date) {
            guard seconds <= Self.longestWait else { return nil }
            self.init(retryAfter: .seconds(seconds))
        } else if header.hourRemaining != nil || header.minuteRemaining != nil {
            self.init()
        } else {
            return nil
        }
    }

    /// How many seconds Apple says to wait, when it does: `Retry-After`
    /// gives seconds or a date (RFC 9110, 10.2.3).
    static func retryAfter(_ response: HTTPURLResponse, at date: Date) -> TimeInterval? {
        let value = response.value(forHTTPHeaderField: "Retry-After")
        guard let value = value?.trimmingCharacters(in: .whitespaces), !value.isEmpty else { return nil }
        if let seconds = Int(value) { return TimeInterval(max(0, seconds)) }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return formatter.date(from: value).map { max(0, $0.timeIntervalSince(date)) }
    }
}
