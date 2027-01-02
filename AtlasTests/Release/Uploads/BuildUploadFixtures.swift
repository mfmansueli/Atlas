//
//  BuildUploadFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Builds and uploads of 1.4, minutes before "now" (Nov 16, 2026, 12:00 UTC).
enum BuildUploadFixtures {
    static let now = Date(timeIntervalSince1970: 1_794_830_400)

    static func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }

    static func build(_ number: String, _ processing: ReleaseBuild.Processing = .valid, minutesAgo: Double = 60) -> ReleaseBuild {
        ReleaseBuild(id: "b\(number)", number: number, uploaded: ago(minutesAgo), processing: processing)
    }

    static func upload(
        _ number: String, _ state: BuildUpload.State, minutesAgo: Double = 60, errors: [BuildUploadReason] = [], warnings: [BuildUploadReason] = [],
        infos: [BuildUploadReason] = [], buildID: String? = nil, id: String? = nil
    ) -> BuildUpload {
        BuildUpload(
            id: id ?? "u\(number)", number: number, created: ago(minutesAgo), uploaded: state == .awaitingUpload ? nil : ago(minutesAgo), state: state,
            errors: errors, warnings: warnings, infos: infos, buildID: buildID
        )
    }

    static let missingPurpose = BuildUploadReason(code: "90683", description: "Missing purpose string in Info.plist.")
    static let largeIcon = BuildUploadReason(code: "90717", description: "Invalid large app icon.")
}
