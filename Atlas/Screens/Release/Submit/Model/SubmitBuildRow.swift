//
//  SubmitBuildRow.swift
//  Atlas
//

import Foundation

/// A row of "Build for 1.4": a build, or a try Apple made no build of.
struct SubmitBuildRow: Identifiable, Hashable, Sendable {
    /// The build's id, or the upload's.
    var id: String
    /// "submit.build.212", "submit.upload.214".
    var identifier: String
    /// Nil when there's nothing to choose.
    var buildID: ReleaseBuild.ID?
    /// "1.4 (212)".
    var title: String
    /// When it was uploaded, and why it can't be chosen.
    var detail: String
    /// It can go to App Review.
    var canBeChosen: Bool
    /// Apple's codes and texts about its upload.
    var details: String?

    /// The ones that can go first, the newest on top; then the ones that
    /// can't, tries without a build among them, in the order they were
    /// sent.
    static func rows(_ tries: BuildTries, version: String, now: Date) -> [SubmitBuildRow] {
        let ready = tries.builds.filter(\.isSelectable).map { row($0, tries: tries, version: version, now: now) }
        let others = tries.builds.filter { !$0.isSelectable }.map { (date: $0.uploaded, row: row($0, tries: tries, version: version, now: now)) }
            + tries.withoutBuild.map { (date: $0.date, row: row($0, version: version, now: now)) }
        return ready + others.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }.map(\.row)
    }

    private static func row(_ build: ReleaseBuild, tries: BuildTries, version: String, now: Date) -> SubmitBuildRow {
        let upload = tries.upload(of: build)
        let status = build.isRefused ? upload.flatMap { $0.state == .failed ? $0.statusText : nil } ?? build.detail : build.detail
        let detail = build.isSelectable
            ? [build.detail, upload?.warningText].compactMap(\.self).joined(separator: " · ")
            : dated(status, uploaded: build.uploaded, now: now)
        return SubmitBuildRow(
            id: build.id, identifier: "submit.build.\(build.number)", buildID: build.id, title: build.title(version: version), detail: detail,
            canBeChosen: build.isSelectable, details: upload?.details
        )
    }

    private static func row(_ upload: BuildUpload, version: String, now: Date) -> SubmitBuildRow {
        SubmitBuildRow(
            id: upload.id, identifier: "submit.upload.\(upload.number)", title: "\(version) (\(upload.number))",
            detail: dated(upload.statusText, uploaded: upload.uploaded, now: now), canBeChosen: false, details: upload.details
        )
    }

    /// "Uploaded 12 minutes ago · Apple is still processing it".
    private static func dated(_ status: String, uploaded: Date?, now: Date) -> String {
        guard let uploaded else { return status }
        let relative = RelativeDateTimeFormatter()
        relative.unitsStyle = .full
        let ago = relative.localizedString(for: uploaded, relativeTo: now)
        let when = now.timeIntervalSince(uploaded) < 86400
            ? String(localized: "Uploaded \(ago)", comment: "kind:description · a build, 12 minutes ago")
            : String(localized: "Uploaded \(uploaded.formatted(.dateTime.month(.abbreviated).day()))")
        return "\(when) · \(status)"
    }
}
