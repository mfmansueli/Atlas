//
//  AppInformationChangeBuilder+ReviewerFiles.swift
//  Atlas
//

import Foundation

/// App Review's files: one change per file added, which the push uploads
/// (`ReviewerFilePush`), and one per file removed. The upload names the
/// version rather than its App Review details, which may not exist yet.
extension AppInformationChangeBuilder {
    private var addedFilePrefix: String { changeID(.appReview, "\(reviewVersionID ?? "none").addFile.") }
    private var removedFilePrefix: String { changeID(.appReview, "\(reviewVersionID ?? "none").removeFile.") }

    func removedFileChangeID(_ fileID: ReviewerFile.ID) -> String { removedFilePrefix + fileID }

    /// Nil without a version to add it to.
    func addedFileChange(_ file: ChosenReviewerFile, source: ChangeSource = .you) -> PendingChange? {
        guard let versionID = reviewVersionID else { return nil }
        let push = ReviewerFilePush(
            versionID: versionID, fileName: file.fileName, fileSize: file.fileSize, path: file.path, checksum: file.checksum
        )
        return PendingChange(
            id: addedFilePrefix + file.id,
            appID: appID,
            section: .appInformation,
            group: group(.appReview),
            title: fileTitle,
            oldValue: String(localized: "None"),
            newValue: ReviewerFile.summary(fileName: file.fileName, fileSize: file.fileSize),
            source: source,
            requests: [push.request]
        )
    }

    func removedFileChange(_ file: ReviewerFile, source: ChangeSource = .you) -> PendingChange {
        PendingChange(
            id: removedFileChangeID(file.id),
            appID: appID,
            section: .appInformation,
            group: group(.appReview),
            title: fileTitle,
            oldValue: file.summary,
            newValue: String(localized: "Removed", comment: "kind:status · Review & Push, a file for the reviewer that goes"),
            source: source,
            requests: [ReviewerFilePush.delete(id: file.id)]
        )
    }

    private var fileTitle: String {
        reviewTitle(String(localized: "File for the reviewer", comment: "kind:label · Review & Push, a file attached for App Review"))
    }

    /// The uploads queued for this version, oldest first.
    func addedFiles(in changes: [PendingChange]) -> [(change: PendingChange, push: ReviewerFilePush)] {
        let prefix = addedFilePrefix
        return changes.filter { $0.id.hasPrefix(prefix) }.sorted { $0.createdAt < $1.createdAt }.compactMap { change in
            change.requests.first.flatMap(ReviewerFilePush.init).map { (change, $0) }
        }
    }

    /// The page's rows: what App Store Connect has, then what waits.
    func reviewerFileItems(_ files: [ReviewerFile], with changes: [PendingChange]) -> [ReviewerFileItem] {
        let ids = Set(changes.map(\.id))
        return files.map { ids.contains(removedFileChangeID($0.id)) ? .leaving($0) : .onApple($0) }
            + addedFiles(in: changes).map { .waiting(changeID: $0.change.id, push: $0.push) }
    }

    /// Whether `change` adds or removes a file for the reviewer.
    static func isReviewerFile(_ change: PendingChange) -> Bool {
        change.requests.contains { $0.path.hasPrefix(ReviewerFilePush.collectionPath) }
    }
}
