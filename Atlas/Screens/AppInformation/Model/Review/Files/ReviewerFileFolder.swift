//
//  ReviewerFileFolder.swift
//  Atlas
//

import Foundation

/// Where files for the reviewer wait for the push: `Application
/// Support/Atlas/ReviewerFiles/<appID>/<id>.<ext>`, so the push reads them
/// even if the originals move. They may be private (a license, a contract),
/// so copies nothing waits for are deleted (`prune`). An encryption
/// declaration's document waits the same way, in a folder of its own. DEBUG
/// scenes and unit tests write to a temporary folder.
struct ReviewerFileFolder: Sendable {
    let root: URL
    /// Apple names no kinds of files for an encryption declaration.
    var takesAnyKind = false

    static var shared: ReviewerFileFolder {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return temporary }
        #endif
        return ReviewerFileFolder(root: URL.applicationSupportDirectory.appending(path: "Atlas/ReviewerFiles"))
    }

    /// Encryption declarations' documents.
    static var encryptionDocuments: ReviewerFileFolder {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil {
            return ReviewerFileFolder(root: FileManager.default.temporaryDirectory.appending(path: "AtlasEncryptionDocuments"), takesAnyKind: true)
        }
        #endif
        return ReviewerFileFolder(root: URL.applicationSupportDirectory.appending(path: "Atlas/EncryptionDocuments"), takesAnyKind: true)
    }

    static var temporary: ReviewerFileFolder {
        ReviewerFileFolder(root: FileManager.default.temporaryDirectory.appending(path: "AtlasReviewerFiles"))
    }

    private func folder(appID: StoreApp.ID) -> URL { root.appending(path: appID) }

    /// Checks `source` and keeps a copy; throws `ReviewerFileProblem`.
    func keep(_ source: URL, appID: StoreApp.ID) throws -> ChosenReviewerFile {
        let fileName = source.lastPathComponent
        guard let values = try? source.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey]) else {
            throw ReviewerFileProblem.unreadable(fileName: fileName)
        }
        guard values.isDirectory != true else { throw ReviewerFileProblem.folder(fileName: fileName) }
        guard takesAnyKind || ReviewerFileType.accepts(fileName) else { throw ReviewerFileProblem.otherType(fileName: fileName) }
        guard values.fileSize != 0 else { throw ReviewerFileProblem.empty(fileName: fileName) }
        let id = UUID().uuidString
        let copy = folder(appID: appID).appending(path: "\(id).\(ReviewerFileType.pathExtension(of: fileName))")
        do {
            try FileManager.default.createDirectory(at: copy.deletingLastPathComponent(), withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: copy)
            // A demo video can be large: mapped, not read into memory.
            let data = try Data(contentsOf: copy, options: .mappedIfSafe)
            return ChosenReviewerFile(
                id: id, fileName: fileName, fileSize: data.count, checksum: ScreenshotPNG.checksum(data), path: copy.path(percentEncoded: false)
            )
        } catch {
            try? FileManager.default.removeItem(at: copy)
            throw ReviewerFileProblem.unreadable(fileName: fileName)
        }
    }

    /// Keeps bytes an assistant sent as `fileName`; throws
    /// `ReviewerFileProblem`.
    func keep(_ data: Data, fileName: String, appID: StoreApp.ID) throws -> ChosenReviewerFile {
        // A name, never a path.
        let name = (fileName as NSString).lastPathComponent
        let scratch = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: scratch) }
        do {
            try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
            try data.write(to: scratch.appending(path: name))
        } catch {
            throw ReviewerFileProblem.unreadable(fileName: name)
        }
        return try keep(scratch.appending(path: name), appID: appID)
    }

    /// Deletes the app's copies made before `date` that no change in `paths`
    /// waits to upload. Newer ones stay: Undo may bring their change back.
    func prune(appID: StoreApp.ID, keeping paths: Set<String>, madeBefore date: Date) {
        let kept = Set(paths.map { ($0 as NSString).lastPathComponent })
        let files = try? FileManager.default.contentsOfDirectory(at: folder(appID: appID), includingPropertiesForKeys: [.addedToDirectoryDateKey])
        for file in files ?? [] where !kept.contains(file.lastPathComponent) {
            guard let added = try? file.resourceValues(forKeys: [.addedToDirectoryDateKey]).addedToDirectoryDate, added < date else { continue }
            try? FileManager.default.removeItem(at: file)
        }
    }
}
