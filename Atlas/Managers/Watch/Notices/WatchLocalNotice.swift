//
//  WatchLocalNotice.swift
//  Atlas
//

import Foundation

/// The notification for a finding only the person answers
/// (`WatchSignalKind.isLocalOnly`): a version that can't be submitted yet,
/// or one App Review sent back. Sent through Settings → Notifications'
/// "needs you" switch.
struct WatchLocalNotice: Hashable, Sendable {
    let title: String
    let body: String
    /// The same for a finding each time, so a newer one replaces it; a
    /// rejection replaces the status notification that announced it.
    let identifier: String

    /// Nil for the kinds an assistant takes.
    init?(signal: WatchSignal, inputs: WatchInputs) {
        let name = [inputs.appName, inputs.version?.versionString].compactMap(\.self).joined(separator: " ")
        switch signal.kind {
        case .submissionBlocked:
            let phrases = inputs.blockers.map(\.phrase)
            guard !phrases.isEmpty else { return nil }
            title = String(localized: "\(name) can’t go to App Review yet", comment: "kind:notification · title")
            body = String(localized: "To submit, \(phrases.formatted(.list(type: .and))).")
            identifier = "watch.\(signal.identity)"
        case .versionRejected:
            title = String(localized: "App Review sent \(name) back", comment: "kind:notification · title")
            body = String(
                localized: "Read Apple’s message in App Store Connect, then fix it and submit again from the version card.",
                comment: "kind:notification · body"
            )
            identifier = "release.\(signal.appID)"
        case .appReviewRisk, .eventDeadline, .whatsNewMissing, .crashesWorse, .reviewsAfterRelease:
            return nil
        }
    }
}
