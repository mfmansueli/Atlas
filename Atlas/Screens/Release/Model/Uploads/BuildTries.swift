//
//  BuildTries.swift
//  Atlas
//

import Foundation

/// A version's builds read together with the tries to send one: which try
/// became which build, and the ones that never did.
struct BuildTries: Hashable, Sendable {
    /// Newest first.
    let builds: [ReleaseBuild]
    /// Newest first.
    let uploads: [BuildUpload]

    init(builds: [ReleaseBuild], uploads: [BuildUpload]) {
        self.builds = builds
        // Apple orders them by the day it had them, which a try that never
        // finished doesn't have.
        self.uploads = uploads.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }

    /// The try `build` came out of.
    func upload(of build: ReleaseBuild) -> BuildUpload? {
        uploads.first { $0.buildID == build.id } ?? uploads.first { became($0, build) }
    }

    /// The tries without a build in the list that still say something: sent
    /// after every build there is, and either the newest or still with
    /// Apple. One refused before a build that arrived is over.
    var withoutBuild: [BuildUpload] {
        let open = uploads.filter { upload in
            upload.state != .complete && isNewerThanBuilds(upload) && !builds.contains { became(upload, $0) }
        }
        return open.enumerated().filter { $0.offset == 0 || $0.element.state == .processing }.map(\.element)
    }

    /// The newest try while it isn't a build that's ready: still with
    /// Apple, or refused. Nil when the newest one is ready, or nothing was
    /// sent.
    var latestUnfinished: BuildUpload? {
        if let upload = withoutBuild.first { return upload }
        guard let build = builds.first, build.processing != .valid else { return nil }
        var upload = upload(of: build) ?? BuildUpload(id: build.id, number: build.number, state: .processing)
        upload.uploaded = build.uploaded ?? upload.uploaded
        upload.state = build.isRefused ? .failed : .processing
        upload.buildID = build.id
        return upload
    }

    /// Apple links a try to its build; without the link the number tells,
    /// unless the try failed and the build didn't: that's a second try with
    /// a number already used.
    private func became(_ upload: BuildUpload, _ build: ReleaseBuild) -> Bool {
        if let id = upload.buildID { return id == build.id }
        return upload.number == build.number && (upload.state != .failed || build.isRefused)
    }

    private func isNewerThanBuilds(_ upload: BuildUpload) -> Bool {
        guard let newest = builds.compactMap(\.uploaded).max() else { return true }
        return upload.date.map { $0 > newest } ?? false
    }
}
