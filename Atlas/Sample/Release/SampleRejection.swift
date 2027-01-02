//
//  SampleRejection.swift
//  Atlas
//

import Foundation

/// What App Review's message asks for when the person chooses Show a
/// Rejection: three fixes, already read from it. Lumen has no sign-in, so
/// it's about the subscription.
enum SampleRejection {
    /// What App Review would write: the Submit sheet shows it where an
    /// account has to open App Store Connect.
    static let message = SampleText.rejectionMessage(SampleFacts.subscription)

    static func report(version: String) -> RejectionReport {
        RejectionReport(
            appID: SampleApps.AppID.lumen, versionString: version, client: SampleStage.client, receivedAt: .now,
            summary: "they couldn’t find where to buy \(SampleFacts.subscription).",
            fixes: [
                RejectionFix(id: "1", title: "Say where the subscription is", line: "The note is written", place: .reviewInformation),
                RejectionFix(id: "2", title: "Check the phone number", line: "App Review may call you", place: .reviewInformation),
                RejectionFix(id: "3", title: "Reply to App Review", line: "The answer is written; you send it", place: .reply),
            ]
        )
    }
}
