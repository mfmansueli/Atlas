//
//  AppInformationDebugScenes+ReviewerFiles.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// App Review's files for the reviewer on Lumen Journal:
///
/// - `info-files`: a license App Store Connect has, a demo video being
///   processed, an old one leaving and one Apple couldn't read; a new demo
///   waiting in Review & Push; a file of another kind just refused.
/// - `info-files-empty`: none yet.
/// - `info-files-contact`: a version without App Review details: the contact
///   comes first.
extension AppInformationDebugScenes {
    static let reviewerFileIDs = ["info-files", "info-files-empty", "info-files-contact"]

    static let reviewerFiles = [
        ReviewerFile(id: "file-license", fileName: "Music license 2026.pdf", fileSize: 1_248_000),
        ReviewerFile(id: "file-demo", fileName: "Weekly reflections demo.mp4", fileSize: 48_210_000, state: .processing),
        ReviewerFile(id: "file-old", fileName: "Demo 1.3.mp4", fileSize: 31_900_000),
        ReviewerFile(id: "file-broken", fileName: "Test plan.numbers", fileSize: 88000, state: .failed),
    ]

    @MainActor
    static func reviewerFilesScene(_ id: String) -> AnyView? {
        switch id {
        case "info-files":
            return scene(reviewerFiles: reviewerFiles) { model in
                model.page = .appReview
                await model.loadReviewerFiles()
                if let old = model.reviewerFileItems.first(where: { $0.id == "file-old" }) { model.removeReviewerFile(old) }
                let chosen = ChosenReviewerFile(
                    id: "debug-demo", fileName: "Lumen 1.4 demo.mp4", fileSize: 26_400_000, checksum: "9e107d9d372bb6826bd81d3542a419d6",
                    path: "/tmp/lumen-demo.mp4"
                )
                if let change = model.builder.addedFileChange(chosen) { model.apply(change, id: change.id) }
                model.reviewerFileProblem = ReviewerFileProblem.otherType(fileName: "Storyboard.key").localizedDescription
            }
        case "info-files-empty":
            return scene { $0.page = .appReview }
        case "info-files-contact":
            var content = SampleAppInformationContent.lumen(versionID: nil)
            content.ids.reviewDetailID = nil
            content.review = AppReviewValues()
            return scene(lumenContent: content) { $0.page = .appReview }
        default:
            return nil
        }
    }
}
#endif
