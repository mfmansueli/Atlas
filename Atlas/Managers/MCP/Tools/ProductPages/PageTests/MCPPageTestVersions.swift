//
//  MCPPageTestVersions.swift
//  Atlas
//

import Foundation

/// The versions of the page an assistant sends with `propose_page_test`:
/// each with an icon of the build, screenshots and App Previews, from files
/// it uploaded. They're checked like the ones a person chooses, all of them
/// before any is kept on this Mac.
@MainActor
struct MCPPageTestVersions {
    private enum Files {
        case screenshots([ProductPageChosenFile])
        case appPreviews([ProductPageChosenVideo])
    }

    private struct Chosen {
        var locale: String?
        var device: ProductPageDevice
        var files: Files
    }

    private struct Version {
        var icon: PageTestIcon?
        var chosen: [Chosen] = []
    }

    let app: StoreApp
    let snapshot: PageTestSnapshot
    let workspace: MCPWorkspace
    let folder: ProductPageFilesFolder
    let client: String
    var images: ScreenshotHandUploads = .shared
    var videos: AppPreviewUploads = .shared

    /// What keeps them out, each with its fix.
    private(set) var problems: [String] = []
    /// What the person still has to do with them.
    private(set) var notes: [String] = []
    private var versions: [Version] = []
    private var usedImages: [String] = []
    private var usedVideos: [String] = []

    init(app: StoreApp, snapshot: PageTestSnapshot, workspace: MCPWorkspace, folder: ProductPageFilesFolder, client: String) {
        self.app = app
        self.snapshot = snapshot
        self.workspace = workspace
        self.folder = folder
        self.client = client
    }

    // MARK: - Checking

    mutating func read(_ items: [JSONValue]) throws {
        if items.isEmpty || items.count > PageTestDraft.maximumVersions {
            problems.append(String(localized: "versions has \(items.count); send 1 to \(PageTestDraft.maximumVersions).", comment: "kind:error"))
            return
        }
        for (index, item) in items.enumerated() {
            let place = "versions[\(index)]"
            var version = Version()
            if let name = item["icon"]?.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
                version.icon = PageTestIcon(name: name)
                if !snapshot.hasIcon(named: name) { notes.append(missingIcon(name, in: index)) }
            }
            for (key, media) in [("screenshots", ProductPageMedia.screenshots), ("appPreviews", .appPreviews)] {
                for (number, set) in (item[key]?.arrayValue ?? []).enumerated() {
                    if let chosen = try chosen(set, media: media, place: "\(place).\(key)[\(number)]") { version.chosen.append(chosen) }
                }
            }
            if version.icon == nil, version.chosen.isEmpty, problems.isEmpty {
                problems.append(String(localized: "\(place) changes nothing: give it icon, screenshots or appPreviews.", comment: "kind:error"))
            }
            versions.append(version)
        }
    }

    private func missingIcon(_ name: String, in index: Int) -> String {
        String(localized: """
        \(PageTestDraft.title(at: index))’s icon “\(name)” isn’t in build \(snapshot.buildNumber ?? "?"), the one on the App Store, \
        so the test can’t start with it: the person adds it to the app first, or keeps the icon the app has. testIcons lists the \
        ones the build has.
        """, comment: "kind:other")
    }

    private mutating func chosen(_ set: JSONValue, media: ProductPageMedia, place: String) throws -> Chosen? {
        guard let name = set["device"]?.stringValue else {
            throw MCPToolError.invalidArgument(name: "\(place).device", expected: "iphone or ipad")
        }
        let device = try ProposePageScreenshotFilesTool.device(name)
        var locale: String?
        if let code = set["locale"]?.stringValue, !code.isEmpty {
            guard let found = StoreLocaleCatalog.resolve(code).locale?.code, snapshot.languages.contains(found) else {
                let listed = snapshot.languages.joined(separator: ", ")
                problems.append(String(localized: "\(place): \(code) isn’t one of the page’s languages (\(listed)).", comment: "kind:error"))
                return nil
            }
            locale = found
        }
        let ids = (set["fileIds"]?.arrayValue ?? []).compactMap { $0.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard !ids.isEmpty else {
            problems.append(String(localized: "\(place): send fileIds, the ones the upload link returned, in order.", comment: "kind:error"))
            return nil
        }
        let files: Files
        switch media {
        case .screenshots:
            let images = ids.compactMap(image)
            guard isWhole(images.count, of: ids, place: place, link: "fileUploadURL") else { return nil }
            problems += ProductPageFileCheck.problems(images, device: device).map { "\(place): \($0)" }
            files = .screenshots(images)
            usedImages += ids
        case .appPreviews:
            let videos = ids.compactMap(video)
            guard isWhole(videos.count, of: ids, place: place, link: "appPreviewUploadURL") else { return nil }
            problems += ProductPageVideoCheck.problems(videos, device: device).map { "\(place): \($0)" }
            files = .appPreviews(videos)
            usedVideos += ids
        }
        return Chosen(locale: locale, device: device, files: files)
    }

    private mutating func isWhole(_ found: Int, of ids: [String], place: String, link: String) -> Bool {
        if found == ids.count { return true }
        problems.append(String(localized: """
        \(place): not every fileId is an upload for \(app.name) in this launch. Send each file to get_screenshot_context’s \(link) first.
        """, comment: "kind:error"))
        return false
    }

    private func image(_ id: String) -> ProductPageChosenFile? {
        guard let upload = images.upload(id: id, appID: app.id),
              let data = try? workspace.services.screenshots.handFiles.data(for: upload.file, appID: app.id) else { return nil }
        return ProductPageChosenFile(fileName: upload.file.fileName, data: data, pixelSize: upload.file.pixelSize)
    }

    private func video(_ id: String) -> ProductPageChosenVideo? {
        guard let upload = videos.upload(id: id, appID: app.id),
              let data = try? Data(contentsOf: URL(fileURLWithPath: upload.file.path), options: .mappedIfSafe) else { return nil }
        return ProductPageChosenVideo(
            fileName: upload.file.fileName, data: data, pixelSize: upload.pixelSize, seconds: upload.seconds,
            framesPerSecond: upload.facts?.framesPerSecond, codec: upload.facts?.codec, audioChannels: upload.facts?.audioChannels
        )
    }

    // MARK: - Keeping

    /// Copies the files and lets go of their uploads.
    func save() throws -> [PageTestVersionDraft] {
        let made = try versions.map { version in
            var draft = PageTestVersionDraft(icon: version.icon, suggestedBy: client)
            for chosen in version.chosen {
                let (media, files) = switch chosen.files {
                case let .screenshots(images): try (ProductPageMedia.screenshots, folder.save(images, appID: app.id))
                case let .appPreviews(videos): try (ProductPageMedia.appPreviews, folder.save(videos, appID: app.id))
                }
                draft.put(PageTestSet(locale: chosen.locale, displayType: chosen.device.displayType, media: media, files: files))
            }
            return draft
        }
        usedImages.forEach(images.remove)
        usedVideos.forEach(videos.remove)
        return made
    }
}
