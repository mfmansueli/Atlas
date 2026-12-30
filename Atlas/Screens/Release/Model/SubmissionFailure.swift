//
//  SubmissionFailure.swift
//  Atlas
//

import Foundation

/// Where a Submit stopped and why. When App Store Connect refuses
/// something, what this try had added is taken out again, so no
/// half-filled draft is left behind; when the connection fails, the draft
/// stays and the next try goes on from it.
struct SubmissionFailure: LocalizedError, Sendable {
    enum Step: Hashable, Sendable {
        case attachBuild
        case encryption
        case release
        case phasedRelease
        case readSubmissions
        case createSubmission
        case add(ReviewItemPart)
        case remove(ReviewItemPart)
        case send
        /// Apple already has a submission with a version (or one without)
        /// for the platform, and takes one of each.
        case placeTaken(withVersion: Bool)
        /// The version went meanwhile.
        case alreadySent
        /// Somebody put these in the draft since the sheet read it.
        case someoneAdded([String])
        /// More than Apple takes at once.
        case tooMany
    }

    var step: Step
    /// App Store Connect's words, as the error template gives them.
    var message: String
    /// A draft still in App Store Connect with what was added before.
    var leavesDraft = false
    var underlying: AppStoreConnectError?

    var errorDescription: String? { message }

    /// App Store Connect said no, so trying the same again changes
    /// nothing. A lost connection, a full hour or Apple's own failure
    /// isn't one.
    var isRefusal: Bool {
        switch underlying {
        case .rejected, .forbidden, .notFound: true
        case let .server(statusCode, _, _, _): statusCode < 500
        case .invalidPrivateKey, .unauthorized, .rateLimited, .invalidResponse, .unexpectedPayload, nil: false
        }
    }

    /// The things it's about, among `parts`: the one the step added, else
    /// the ones App Store Connect's reasons name.
    func refusedParts(among parts: [ReviewItemPart]) -> [ReviewItemPart] {
        guard isRefusal else { return [] }
        switch step {
        case let .add(part): return [part]
        case .send: return parts.filter { AppStoreConnectError.names($0.resourceID, in: message) }
        case .attachBuild, .encryption, .release, .phasedRelease, .readSubmissions, .createSubmission, .remove, .placeTaken, .alreadySent, .someoneAdded,
             .tooMany:
            return []
        }
    }

    /// Runs one step, turning an error into a failure at that step.
    static func at<T>(_ step: Step, isolation _: isolated (any Actor)? = #isolation, _ work: () async throws -> T) async throws -> T {
        do {
            return try await work()
        } catch {
            // App Store Connect's refusals already read as the error template
            // (Atlas's sentence, then Apple's words under Details); anything
            // else (the network, the system) goes through it here.
            let message = error is AppStoreConnectError
                ? error.localizedDescription
                : AppleErrorCopy(String(localized: "This step didn’t go through.", comment: "kind:error"), error: error).text
            throw SubmissionFailure(step: step, message: message, underlying: error as? AppStoreConnectError)
        }
    }
}
