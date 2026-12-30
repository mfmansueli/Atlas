//
//  AppInformationViewModel+ReviewerFiles.swift
//  Atlas
//

import Foundation

// Files for the reviewer, on App Review: what App Store Connect has with the
// version's App Review details, with what waits in Review & Push on top.
// Adding and removing are changes of their own, never an assistant's.
extension AppInformationViewModel {
    /// The App Review details' ID, once App Store Connect has them.
    var reviewerFilesDetailID: String? {
        guard let id = content?.ids.reviewDetailID, !id.contains("{") else { return nil }
        return id
    }

    /// Reads the files; Try Again calls it too. A next version App Store
    /// Connect doesn't have yet has none.
    func loadReviewerFiles() async {
        await pruneReviewerFiles()
        // Another version's files don't stand in for this one's.
        if reviewerFilesReadFor != reviewerFilesDetailID { reviewerFiles = .idle }
        reviewerFilesReadFor = reviewerFilesDetailID
        guard let detailID = reviewerFilesDetailID else {
            reviewerFiles = content == nil ? .idle : .loaded([])
            return
        }
        if reviewerFiles.value == nil { reviewerFiles = .loading }
        do {
            let files = try await services.reviewerFiles(detailID: detailID)
            guard detailID == reviewerFilesDetailID else { return }
            reviewerFiles = .loaded(files)
        } catch {
            reviewerFiles = .failed(String(localized: "Couldn’t load the reviewer’s files.", comment: "kind:error · App Review"))
        }
    }

    /// App Store Connect's files with the queue on top.
    var reviewerFileItems: [ReviewerFileItem] {
        builder.reviewerFileItems(reviewerFiles.value ?? [], with: changes)
    }

    /// App Store Connect keeps the files with the contact: it has it, or
    /// the queue sends it first.
    var canAddReviewerFiles: Bool {
        guard let content, content.canEditReview else { return false }
        guard content.ids.reviewDetailID != nil else { return queue.change(id: builder.newReviewDetailChangeID)?.isBlocked == false }
        // A next version's: with the contact it starts with or was given.
        return reviewerFilesDetailID != nil || review?.email.isEmpty == false
    }

    /// The section shows, also under "Only fields with suggestions or
    /// changes" while something of it waits.
    var showsReviewerFiles: Bool {
        !showsOnlySuggestedFields || reviewerFileItems.contains(where: \.isPending)
    }

    /// Copies the files into Atlas's folder and queues one change each. The
    /// first one that can't go says why; the others are added.
    func addReviewerFiles(_ urls: [URL]) async {
        guard canAddReviewerFiles, !isAddingReviewerFiles else { return }
        isAddingReviewerFiles = true
        defer { isAddingReviewerFiles = false }
        reviewerFileProblem = nil
        for url in urls {
            let (folder, appID) = (reviewerFileFolder, app.id)
            // Copying and checking a long video takes a moment.
            let kept = await Task.detached { Result { try folder.keep(url, appID: appID) } }.value
            do {
                try queue(kept.get())
            } catch {
                reviewerFileProblem = reviewerFileProblem ?? error.localizedDescription
            }
        }
    }

    private func queue(_ file: ChosenReviewerFile) throws {
        guard !builder.addedFiles(in: changes).contains(where: { $0.push.checksum == file.checksum }) else {
            throw ReviewerFileProblem.alreadyThere(fileName: file.fileName)
        }
        guard let change = builder.addedFileChange(file) else { return }
        apply(change, id: change.id)
    }

    /// Takes a waiting file out of Review & Push, or queues the removal of
    /// one App Store Connect has.
    func removeReviewerFile(_ item: ReviewerFileItem) {
        reviewerFileProblem = nil
        switch item {
        case let .onApple(file):
            let change = builder.removedFileChange(file)
            apply(change, id: change.id)
        case let .waiting(changeID, _):
            queue.discard(id: changeID)
        case .leaving:
            break
        }
    }

    /// Takes back a removal that isn't pushed.
    func keepReviewerFile(_ item: ReviewerFileItem) {
        guard case let .leaving(file) = item else { return }
        queue.discard(id: builder.removedFileChangeID(file.id))
    }

    /// Once the next version is started, files still queued for the one on
    /// the App Store go with it, like the rest of App Review.
    func carryReviewerFiles(from old: AppInformationChangeBuilder, into next: QueuedAppVersion) {
        for (change, push) in old.addedFiles(in: queue.changes(for: app.id)) {
            let file = ChosenReviewerFile(
                id: UUID().uuidString, fileName: push.fileName, fileSize: push.fileSize, checksum: push.checksum, path: push.path
            )
            guard var moved = builder.addedFileChange(file, source: change.source) else { continue }
            moved.createdAt = change.createdAt
            queue.discard(id: change.id)
            queue.upsert(next.tie(moved))
        }
    }

    /// Deletes the copies of a day ago that nothing waits to upload.
    private func pruneReviewerFiles() async {
        let paths = Set(queue.changes(for: app.id).flatMap(\.requests).compactMap { ReviewerFilePush($0)?.path })
        let (folder, appID, date) = (reviewerFileFolder, app.id, now().addingTimeInterval(-86400))
        await Task.detached { folder.prune(appID: appID, keeping: paths, madeBefore: date) }.value
    }
}
