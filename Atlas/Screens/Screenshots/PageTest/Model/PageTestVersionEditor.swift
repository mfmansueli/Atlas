//
//  PageTestVersionEditor.swift
//  Atlas
//

import Foundation
import Observation

/// The version sheet: a copy of the version, changed until Add Version or
/// Done puts it in the test. Cancel leaves the test as it was.
@MainActor
@Observable
final class PageTestVersionEditor {
    let title: String
    let isNew: Bool
    let appID: StoreApp.ID
    let icons: [BuildIcon]
    let languages: [String]
    private(set) var version: PageTestVersionDraft

    /// The language whose files show; nil is every language.
    var locale: String?
    var device = ProductPageDevice.iPhone
    /// Why the chosen files don't go.
    var problem: ProductPageFilesProblem?
    private(set) var isReading = false

    @ObservationIgnored private let files: ProductPageFilesFolder

    init(_ version: PageTestVersionDraft?, title: String, appID: StoreApp.ID, snapshot: PageTestSnapshot, files: ProductPageFilesFolder) {
        self.version = version ?? PageTestVersionDraft()
        isNew = version == nil
        self.title = title
        self.appID = appID
        icons = snapshot.icons
        languages = snapshot.languages
        self.files = files
    }

    /// The files of this language, or of every one, on the device shown.
    func chosen(_ media: ProductPageMedia) -> [ProductPageScreenshotsPush.File] {
        version.sets.first { $0.hasSamePlace(as: place(media)) }?.files ?? []
    }

    /// Whether a language without its own files shows the ones for all.
    func usesAll(_ media: ProductPageMedia) -> Bool {
        locale != nil && chosen(media).isEmpty && !version.files(media, on: device.displayType, in: locale ?? "").isEmpty
    }

    private func place(_ media: ProductPageMedia, files: [ProductPageScreenshotsPush.File] = []) -> PageTestSet {
        PageTestSet(locale: locale, displayType: device.displayType, media: media, files: files)
    }

    func remove(_ media: ProductPageMedia) {
        version.put(place(media))
    }

    // MARK: - Files

    func addScreenshots(_ urls: [URL]) {
        let chosen = urls.map { url in
            let data = (try? Data(contentsOf: url)) ?? Data()
            return ProductPageChosenFile(fileName: url.lastPathComponent, data: data, pixelSize: ProductPagesViewModel.pixelSize(of: data))
        }
        addScreenshots(chosen)
    }

    /// Checked like Apple does, then kept on this Mac.
    func addScreenshots(_ chosen: [ProductPageChosenFile]) {
        guard !chosen.isEmpty else { return }
        keep(.screenshots, problems: ProductPageFileCheck.problems(chosen, device: device)) { try files.save(chosen, appID: appID) }
    }

    func addAppPreviews(_ urls: [URL]) async {
        isReading = true
        defer { isReading = false }
        var videos: [ProductPageChosenVideo] = []
        for url in urls {
            let data = (try? Data(contentsOf: url, options: .mappedIfSafe)) ?? Data()
            await videos.append(ProductPageChosenVideo(fileName: url.lastPathComponent, data: data, facts: AppPreviewInspector.facts(of: url)))
        }
        addAppPreviews(videos)
    }

    func addAppPreviews(_ videos: [ProductPageChosenVideo]) {
        guard !videos.isEmpty else { return }
        keep(.appPreviews, problems: ProductPageVideoCheck.problems(videos, device: device)) { try files.save(videos, appID: appID) }
    }

    private func keep(_ media: ProductPageMedia, problems: [String], save: () throws -> [ProductPageScreenshotsPush.File]) {
        guard problems.isEmpty else {
            problem = ProductPageFilesProblem(pageName: title, problems: problems, media: media)
            return
        }
        do {
            try version.put(place(media, files: save()))
        } catch {
            let copy = AppleErrorCopy(String(localized: "The files couldn’t be copied.", comment: "kind:error · page test"), error: error)
            problem = ProductPageFilesProblem(pageName: title, problems: [copy.text], media: media)
        }
    }

    // MARK: - Icon

    /// Nil keeps the app's icon.
    func useIcon(named name: String?) {
        version.icon = name.map { PageTestIcon(name: $0) }
    }

    /// An image on this Mac: its file's name is the icon's, which the app
    /// has to have before the test can start.
    func useImage(at url: URL) {
        let data = (try? Data(contentsOf: url)) ?? Data()
        useImage(ProductPageChosenFile(fileName: url.lastPathComponent, data: data, pixelSize: ProductPagesViewModel.pixelSize(of: data)))
    }

    func useImage(_ image: ProductPageChosenFile) {
        guard let size = image.pixelSize, size.width == size.height, size.width >= Self.iconSide else {
            problem = ProductPageFilesProblem(pageName: title, problems: [
                String(localized: "“\(image.fileName)” isn’t a square PNG or JPEG of 1024 pixels.", comment: "kind:error · page test, a chosen icon"),
            ])
            return
        }
        let name = (image.fileName as NSString).deletingPathExtension
        version.icon = PageTestIcon(name: name, filePath: try? files.save([image], appID: appID).first?.path)
    }

    /// The side of an app icon, in pixels.
    static let iconSide = 1024
}
