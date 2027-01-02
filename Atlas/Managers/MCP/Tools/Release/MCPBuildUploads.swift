//
//  MCPBuildUploads.swift
//  Atlas
//

import Foundation

/// The tries to send a build, for `get_release` and `get_app_versions`:
/// Apple's own codes and texts, which the person's screens keep under
/// Details.
enum MCPBuildUploads {
    /// What both tools say about `uploads`.
    static let help = """
    `uploads`: the tries to send a build, newest first (id, buildNumber, state AWAITING_UPLOAD/PROCESSING/FAILED/COMPLETE, \
    created, uploaded, buildId, and Apple's errors, warnings and infos, each with code and description). A build Apple \
    refused while processing is FAILED here and never in builds; PROCESSING has no progress. Null when the key can't read them.
    """

    static func json(_ uploads: [BuildUpload]?) -> JSONValue {
        uploads.map { .array($0.map(json)) } ?? .null
    }

    private static func json(_ upload: BuildUpload) -> JSONValue {
        [
            "id": .string(upload.id),
            "buildNumber": .string(upload.number),
            "state": .string(upload.state.rawValue),
            "created": date(upload.created),
            "uploaded": date(upload.uploaded),
            "buildId": upload.buildID.map(JSONValue.string) ?? .null,
            "errors": reasons(upload.errors),
            "warnings": reasons(upload.warnings),
            "infos": reasons(upload.infos),
        ]
    }

    private static func date(_ date: Date?) -> JSONValue {
        date.map { .string($0.formatted(.iso8601)) } ?? .null
    }

    private static func reasons(_ reasons: [BuildUploadReason]) -> JSONValue {
        .array(reasons.map { ["code": $0.code.map(JSONValue.string) ?? .null, "description": $0.description.map(JSONValue.string) ?? .null] })
    }
}
