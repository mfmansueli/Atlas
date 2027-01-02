//
//  BuildUpload.swift
//  Atlas
//

import Foundation

/// One try to send a build for the version. Apple keeps the ones it
/// refused here, and never lists them among the builds.
struct BuildUpload: Identifiable, Hashable, Sendable {
    enum State: String, Hashable, Sendable {
        case awaitingUpload = "AWAITING_UPLOAD"
        case processing = "PROCESSING"
        case failed = "FAILED"
        case complete = "COMPLETE"
    }

    var id: String
    /// The build number, e.g. "214".
    var number: String
    /// When the try began.
    var created: Date?
    /// When Apple had it; nil until it has the whole file.
    var uploaded: Date?
    var state: State
    /// Why Apple refused it, in Apple's order.
    var errors: [BuildUploadReason] = []
    var warnings: [BuildUploadReason] = []
    var infos: [BuildUploadReason] = []
    /// The build that came out of it.
    var buildID: ReleaseBuild.ID?

    /// What orders it among the other tries.
    var date: Date? { uploaded ?? created }
}
