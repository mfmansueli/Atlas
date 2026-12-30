//
//  AppStoreConnectClient+Perform.swift
//  Atlas
//

import Foundation

/// How every request with the API key goes: signed, and its refusals told
/// apart.
extension AppStoreConnectClient {
    /// Sends `request` with the key's token and returns Apple's 2xx answer;
    /// anything else is an `AppStoreConnectError`. A read (`GET`) Apple's
    /// server failed on is asked again (`readRetry`), whoever makes it. A
    /// write goes once, whatever happens: one that failed there may have
    /// been made.
    func perform(_ request: URLRequest, notesQuota: Bool = false) async throws -> (data: Data, response: HTTPURLResponse) {
        guard request.isRead else { return try await performOnce(request, notesQuota: notesQuota) }
        return try await readRetry.run { try await performOnce(request, notesQuota: notesQuota) }
    }

    private func performOnce(
        _ request: URLRequest, notesQuota: Bool, isSecondToken: Bool = false
    ) async throws -> (data: Data, response: HTTPURLResponse) {
        let token = try tokens.token(for: credentials, at: now())
        var signed = request
        signed.setValue("Bearer \(token.value)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await transport.send(signed)
        guard let http = response as? HTTPURLResponse else { throw AppStoreConnectError.invalidResponse }
        if notesQuota {
            quota.record(header: http.value(forHTTPHeaderField: "X-Rate-Limit"), keyID: credentials.keyID, at: now())
        }
        if http.statusCode == 401 {
            tokens.forget(token.value, of: credentials)
            // A kept token may have run out by Apple's clock.
            if request.isRead, !token.isNew, !isSecondToken {
                return try await performOnce(request, notesQuota: notesQuota, isSecondToken: true)
            }
        }
        let refusal = refusal(of: request, statusCode: http.statusCode, body: data)
        note(refusal, statusCode: http.statusCode, of: request)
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
