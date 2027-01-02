//
//  AppStoreConnectClient+Perform.swift
//  Atlas
//

import Foundation

/// How every request with the API key goes: signed, and its refusals told
/// apart.
extension AppStoreConnectClient {
    /// Sends `request` with the key's token and returns Apple's 2xx answer;
    /// anything else is an `AppStoreConnectError`. A read (`GET`) asked
    /// while the same one is on its way waits for that answer (`reads`,
    /// `kind`), and one Apple's server failed on is asked again
    /// (`readRetry`), whoever makes it. A write goes once, whatever
    /// happens: one that failed there may have been made, so nothing read
    /// before it answers a read after it.
    func perform(_ request: URLRequest, as kind: AppStoreConnectReadKind) async throws -> AppStoreConnectReads.Answer {
        guard request.isRead, let url = request.url else {
            defer { reads.forget() }
            return try await performOnce(request)
        }
        let key = AppStoreConnectReads.Key(
            keyID: credentials.keyID, url: url, accept: request.value(forHTTPHeaderField: "Accept"), kind: kind
        )
        let takesKept = takesKeptReads && kind == .shared
        // A push's reads have the push's own pause. Sections ask some of
        // theirs the same way (`fetch`), and those wait.
        guard kind != .push || waitingSection != nil else { return try await answer(to: key, request: request, takesKept: takesKept) }
        if takesKept, let kept = reads.kept(key, at: now()) { return kept }
        return try await waiting(for: url) { try await answer(to: key, request: request, takesKept: takesKept) }
    }

    private func answer(to key: AppStoreConnectReads.Key, request: URLRequest, takesKept: Bool) async throws -> AppStoreConnectReads.Answer {
        try await reads.answer(to: key, at: now(), takesKept: takesKept) {
            try await retrying(key.url) { try await performInSlot(request) }
        }
    }

    private func performInSlot(_ request: URLRequest) async throws -> AppStoreConnectReads.Answer {
        guard let slots else { return try await performOnce(request) }
        return try await slots.use { try await performOnce(request) }
    }

    private func performOnce(_ request: URLRequest, isSecondToken: Bool = false) async throws -> AppStoreConnectReads.Answer {
        let token = try tokens.token(for: credentials, at: now())
        var signed = request
        signed.setValue("Bearer \(token.value)", forHTTPHeaderField: "Authorization")

        #if DEBUG
        let start = ContinuousClock.now
        #endif
        let (data, response) = try await transport.send(signed)
        guard let http = response as? HTTPURLResponse else { throw AppStoreConnectError.invalidResponse }
        #if DEBUG
        AppStoreConnectRequestLog.note(request, status: http.statusCode, section: waitingSection, sharing: takesKeptReads, since: start)
        #endif
        if request.isRead {
            quota.record(header: http.value(forHTTPHeaderField: AppStoreConnectRateLimitHeader.name), keyID: credentials.keyID, at: now())
        }
        if http.statusCode == 401 {
            tokens.forget(token.value, of: credentials)
            // A kept token may have run out by Apple's clock.
            if request.isRead, !token.isNew, !isSecondToken {
                return try await performOnce(request, isSecondToken: true)
            }
        }
        let refusal = refusal(of: request, statusCode: http.statusCode, body: data)
        note(refusal, statusCode: http.statusCode, of: request)
        if refusal == .rateLimited, request.isRead {
            if let limit = AppStoreConnectMinuteLimit(http, at: now()) { throw limit }
            quota.noteRetry(after: AppStoreConnectMinuteLimit.retryAfter(http, at: now()), keyID: credentials.keyID, at: now())
        }
        if let refusal { throw refusal }
        return (data, http)
    }

    /// Apple's answer as an error, with the roles that can make the
    /// request; nil for a 2xx.
    private func refusal(of request: URLRequest, statusCode: Int, body: Data) -> AppStoreConnectError? {
        guard !(200..<300).contains(statusCode) else { return nil }
        let need = AppleRoleNeed(method: request.httpMethod ?? "GET", path: request.url?.path() ?? "", keyKind: credentials.kind)
        return AppStoreConnectError(statusCode: statusCode, body: body, needs: need)
    }

    /// For "Needs a team key": what Apple let the person's own key do, or
    /// refused for its role. An agreement to sign isn't the key's doing.
    private func note(_ refusal: AppStoreConnectError?, statusCode: Int, of request: URLRequest) {
        guard let url = request.url, refusal?.isAgreementRefusal != true else { return }
        ownKeyRefusals.note(statusCode: statusCode, method: request.httpMethod ?? "GET", url: url, credentials: credentials)
    }
}
