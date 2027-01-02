//
//  AppStoreConnectClient+Waits.swift
//  Atlas
//

import Foundation

/// How the main window's reads wait when Apple asks for fewer requests
/// (`AppleWaitCenter`).
extension AppStoreConnectClient {
    /// This client for `section`'s reads: refused for too many requests,
    /// they wait and go on by themselves. Everyone else's fail at once, as a
    /// tool an assistant calls has to know.
    func waiting(as section: AppWorkspaceSection) -> AppStoreConnectClient {
        var client = self
        client.waitingSection = waits == nil ? nil : section
        return client
    }

    /// This client for a read whose answer doesn't wait, for who keeps what
    /// it has and asks for the rest later.
    var failingAtOnce: AppStoreConnectClient {
        var client = self
        client.waitingSection = nil
        return client
    }

    /// Waits until Apple takes this key's requests again; false when
    /// nothing waits, or this client's reads don't.
    func outlastWait() async throws -> Bool {
        guard let waits, let waitingSection else { return false }
        return try await waits.outlast(as: waitingSection, keyID: credentials.keyID)
    }

    /// `ask` with the key's wait: as `waitingSection`, or only telling
    /// the sections what Apple said.
    func waiting<Value: Sendable>(for url: URL? = nil, _ ask: @Sendable () async throws -> Value) async throws -> Value {
        guard let waits else { return try await ask() }
        let keyID = credentials.keyID
        if let waitingSection {
            return try await waits.answer(as: waitingSection, keyID: keyID, url: url, refusal: { refusal }, ask: ask)
        }
        do {
            let value = try await ask()
            await waits.answered(keyID: keyID)
            return value
        } catch AppStoreConnectError.rateLimited {
            await waits.refused(refusal, keyID: keyID)
            throw AppStoreConnectError.rateLimited
        }
    }

    /// Asks again as `readRetry` does; while it holds the request back for
    /// a limit per minute, who waits for it can say so.
    func retrying(_ url: URL, _ read: () async throws -> AppStoreConnectReads.Answer) async throws -> AppStoreConnectReads.Answer {
        guard let waits else { return try await readRetry.run(read) }
        let pause = AppleWaitPause(keyID: credentials.keyID, url: url)
        do {
            let answer = try await readRetry.run(read) { await waits.pause(pause, for: $0) }
            await waits.ended(pause)
            return answer
        } catch {
            await waits.ended(pause)
            throw error
        }
    }

    /// What's known of the key's quota now that Apple refused.
    private var refusal: AppleRefusal {
        let date = now()
        return AppleRefusal(
            reported: quota.rateLimit(keyID: credentials.keyID, now: date)?.remaining,
            hour: quota.wait(keyID: credentials.keyID, now: date)
        )
    }
}
