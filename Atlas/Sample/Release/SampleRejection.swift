//
//  SampleRejection.swift
//  Atlas
//

import Foundation

/// What App Review's message asks for when the person chooses Show a
/// Rejection: three fixes, already read from it.
enum SampleRejection {
    static func report(version: String) -> RejectionReport {
        RejectionReport(
            appID: SampleApps.AppID.lumen, versionString: version, client: SampleStage.client, receivedAt: .now,
            summary: "the demo account didn’t sign in.",
            fixes: [
                RejectionFix(id: "1", title: "Update the demo account", line: "You type the password", place: .reviewInformation),
                RejectionFix(id: "2", title: "Say where the subscription is", line: "The note is written", place: .reviewInformation),
                RejectionFix(id: "3", title: "Reply to App Review", line: "The answer is written; you send it", place: .reply),
            ]
        )
    }
}
