//
//  SampleReleaseData+Uploads.swift
//  Atlas
//

import Foundation

// The tries to send Lumen Journal 1.4 a build.
extension SampleReleaseData {
    /// Each build's own try; the Sample App's newest one Apple refused.
    static var uploads: [BuildUpload] {
        let sent = builds.map { build in
            BuildUpload(
                id: "upload-\(build.number)", number: build.number, created: build.uploaded, uploaded: build.uploaded,
                state: build.processing == .processing ? .processing : .complete, buildID: build.id
            )
        }
        return (SampleStage.isOpen ? [refusedUpload] : []) + sent
    }

    /// 214: it says neither why it reads the photos nor has every icon.
    static var refusedUpload: BuildUpload {
        let sent = today.addingTimeInterval(-5 * 60)
        return BuildUpload(
            id: "upload-214", number: "214", created: sent, uploaded: sent, state: .failed,
            errors: [
                BuildUploadReason(
                    code: "90683",
                    description: "Missing purpose string in Info.plist. The Info.plist file should contain a NSPhotoLibraryUsageDescription key "
                        + "with a user-facing purpose string explaining why your app needs the data."
                ),
                BuildUploadReason(code: "90717", description: "Invalid large app icon. The large app icon can’t be transparent or contain an alpha channel."),
            ]
        )
    }

    /// 212 went through, with something Apple wants changed.
    static var warnedUploads: [BuildUpload] {
        uploads.map { upload in
            guard upload.buildID == attachedBuildID else { return upload }
            var warned = upload
            warned.warnings = [BuildUploadReason(
                code: "90725", description: "SDK version issue. This app was built with an older SDK. Later uploads need the newest one."
            )]
            return warned
        }
    }
}
