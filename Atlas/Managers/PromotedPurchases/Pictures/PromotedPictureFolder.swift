//
//  PromotedPictureFolder.swift
//  Atlas
//

import Foundation

/// Where promoted purchases' pictures wait for the push: `Application
/// Support/Atlas/PromotedPictures/<appID>/<file id>.png`, so the push reads
/// them even if the originals move. DEBUG scenes and unit tests write to a
/// temporary folder.
struct PromotedPictureFolder: Sendable {
    let root: URL

    static var shared: PromotedPictureFolder {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return temporary }
        #endif
        return PromotedPictureFolder(root: URL.applicationSupportDirectory.appending(path: "Atlas/PromotedPictures"))
    }

    static var temporary: PromotedPictureFolder {
        PromotedPictureFolder(root: FileManager.default.temporaryDirectory.appending(path: "AtlasPromotedPictures"))
    }

    func url(for file: PromotedPictureFile, appID: StoreApp.ID) -> URL {
        root.appending(path: appID).appending(path: "\(file.id).\(file.pathExtension)")
    }

    /// Checks `data` is a picture Apple takes, and keeps it. Throws
    /// `PromotedPictureProblem`.
    func save(_ data: Data, fileName: String, appID: StoreApp.ID) throws -> PromotedPictureFile {
        let checked = try PromotedPictureCheck.checked(data, fileName: fileName)
        let file = PromotedPictureFile(
            id: UUID().uuidString, fileName: Self.name(fileName, isPNG: checked.isPNG), checksum: ScreenshotPNG.checksum(checked.data),
            byteCount: checked.data.count
        )
        let url = url(for: file, appID: appID)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try checked.data.write(to: url, options: .atomic)
        return file
    }

    /// The kept file with this id, whatever its extension; nil when there's
    /// none. `id` comes from an assistant, so only a plain name is looked up.
    func file(id: String, appID: StoreApp.ID) -> (url: URL, data: Data)? {
        guard !id.isEmpty, id.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" }) else { return nil }
        for ext in ["png", "jpg"] {
            let url = root.appending(path: appID).appending(path: "\(id).\(ext)")
            if let data = try? Data(contentsOf: url) { return (url, data) }
        }
        return nil
    }

    /// The extension always says what the bytes are.
    private static func name(_ fileName: String, isPNG: Bool) -> String {
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension.lowercased()
        let fits = isPNG ? ext == "png" : ["jpg", "jpeg"].contains(ext)
        return fits ? fileName : "\(base.isEmpty ? "picture" : base).\(isPNG ? "png" : "jpg")"
    }
}
