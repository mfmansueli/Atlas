//
//  PromotedPictureDraft.swift
//  Atlas
//

import Foundation
import Observation

/// The picture being chosen in a sheet: a file the person picked or
/// dropped, or one the assistant made. It's checked right away, and what
/// Apple would refuse never becomes the picture.
@MainActor
@Observable
final class PromotedPictureDraft {
    let app: StoreApp
    let folder: PromotedPictureFolder
    private(set) var file: PromotedPictureFile?
    /// Why the last file can't be used.
    private(set) var problem: String?
    /// Apple may reject it: a price in it. The person decides.
    private(set) var warning: String?

    @ObservationIgnored private let reader: PromotedPictureTextCheck.Reader
    @ObservationIgnored private var textCheck: Task<Void, Never>?

    init(app: StoreApp, folder: PromotedPictureFolder, reader: @escaping PromotedPictureTextCheck.Reader = PromotedPictureTextCheck.visionReader) {
        self.app = app
        self.folder = folder
        self.reader = reader
    }

    var url: URL? { file.map { folder.url(for: $0, appID: app.id) } }

    /// "annual.png · the right size".
    var summary: String? {
        file.map { String(localized: "\($0.fileName) · the right size", comment: "kind:status · a promoted purchase's picture passed the check") }
    }

    /// A file from the panel or dropped on the sheet.
    func take(_ url: URL) {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else {
            refuse(PromotedPictureProblem.notAnImage(fileName: url.lastPathComponent).localizedDescription)
            return
        }
        take(data, fileName: url.lastPathComponent)
    }

    func take(_ data: Data, fileName: String) {
        do {
            try use(folder.save(data, fileName: fileName, appID: app.id))
        } catch let error as PromotedPictureProblem {
            refuse(error.localizedDescription)
        } catch {
            refuse(AppleErrorCopy(String(localized: "The picture couldn’t be added.", comment: "kind:error"), error: error).text)
        }
    }

    /// One of the assistant's; it passed every check before it arrived.
    func pick(_ proposal: PromotedPictureProposal) {
        use(proposal.file)
    }

    func clear() {
        textCheck?.cancel()
        file = nil
        problem = nil
        warning = nil
    }

    /// The words in it have been read (tests wait for it).
    func finishTextCheck() async {
        await textCheck?.value
    }

    private func use(_ file: PromotedPictureFile) {
        clear()
        self.file = file
        let url = folder.url(for: file, appID: app.id)
        textCheck = Task { [reader, app] in
            guard let image = (try? Data(contentsOf: url)).flatMap(ScreenshotPNG.image), let lines = await reader(image), !Task.isCancelled else { return }
            warning = PromotedPictureTextCheck.warning(for: PromotedPictureTextCheck.findings(in: lines, appName: app.name))
        }
    }

    /// The picture there was stays: only the new file is refused.
    private func refuse(_ reason: String) {
        problem = reason
    }
}
