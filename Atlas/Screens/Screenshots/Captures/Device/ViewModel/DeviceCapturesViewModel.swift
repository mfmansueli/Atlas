//
//  DeviceCapturesViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// Importing captures for an app that runs on Apple Watch or Apple Vision
/// Pro and not on iPhone or iPad (board 117, README-DS §32). On Apple Watch
/// the capture is the finished screenshot and goes straight into the
/// language's set; on Apple Vision Pro Atlas puts each one in a window under
/// its caption, and the person checks them before they're used. Nothing is
/// stored before the last button, and nothing reaches App Store Connect
/// before a push.
@MainActor
@Observable
final class DeviceCapturesViewModel {
    unowned let screenshots: ScreenshotsViewModel

    /// The sheet: choosing one Apple Watch size, then the files. One sheet
    /// whose content changes, so it has one identity.
    enum Step: Hashable, Identifiable {
        case size(DeviceCaptureSizeChoice)
        case files(DeviceCaptureImport)

        var id: String { "deviceCaptures" }
    }

    var step: Step?
    /// Apple Vision Pro: what Atlas made, waiting for Use.
    var draft: DeviceCaptureDraft?
    /// The draft's screenshot whose caption is open in its sheet.
    var captionItem: DeviceCaptureDraft.Item?
    private(set) var isReading = false
    private(set) var isSaving = false

    init(screenshots: ScreenshotsViewModel) {
        self.screenshots = screenshots
    }

    var device: DeviceSpec.Device { screenshots.context.family.mainDevice }

    /// The language the screenshots go to: the page's.
    var locale: StoreLocale { screenshots.currentPageLocale }

    private var isFinished: Bool { device.spec.pieces.captures == .finished }

    // MARK: - Choosing files

    /// Import Captures… from anywhere: the Captures page with the file
    /// panel open.
    func startImport() {
        screenshots.tab = .captures
        screenshots.captures.isImporterPresented = true
    }

    /// Files chosen in the panel or dropped: reads them and opens the sheet.
    func open(_ urls: [URL], securityScoped: Bool = false) async {
        guard !urls.isEmpty, !isReading else { return }
        isReading = true
        defer { isReading = false }
        let files = await Task.detached(priority: .userInitiated) { DeviceCaptureReader.files(from: urls, securityScoped: securityScoped) }.value
        present(files)
    }

    func present(_ files: [ScreenshotHandChosenFile]) {
        guard !files.isEmpty else {
            screenshots.notice = String(localized: "No PNG or JPEG images there.", comment: "kind:error · Import Captures, a folder without images")
            return
        }
        if isFinished, let choice = DeviceCaptureSizeChoice(files: files, sizes: watchSizes(in: files)) {
            step = .size(choice)
        } else {
            step = .files(importContent(files))
        }
    }

    /// Continue in Choose one size.
    func continueWithSize() {
        guard case let .size(choice) = step else { return }
        step = .files(importContent(choice.chosenFiles))
    }

    /// The import sheet's button: Add n Screenshots on Apple Watch, Continue
    /// on Apple Vision Pro.
    func continueImport() async {
        guard case let .files(content) = step, !content.ready.isEmpty else { return }
        if isFinished { await addFinished(content) } else { makeDraft(content) }
    }

    // MARK: - Apple Watch

    /// The accepted sizes among the files, with what the other languages
    /// have.
    private func watchSizes(in files: [ScreenshotHandChosenFile]) -> [DeviceCaptureSize] {
        let inUse = WatchSizeRule.sizeInUse(screenshots.watchSizesInUse(locale: locale.code))
        return DeviceCaptureSize.sizes(in: files, spec: device.spec, inUse: inUse) { size in
            otherLanguages { size == inUse ? $0 == size : $0 != size }
        }
    }

    /// The other languages with Apple Watch screenshots of a size that
    /// `matches`, in the page's order.
    private func otherLanguages(where matches: (PixelSize) -> Bool) -> [String] {
        let sizes = screenshots.watchSizesByLanguage
        return screenshots.pageLocales.filter { other in
            other.code != locale.code && sizes[other.code].flatMap { WatchSizeRule.sizeInUse($0) }.map(matches) == true
        }
        .map(\.name)
    }

    private func importContent(_ files: [ScreenshotHandChosenFile]) -> DeviceCaptureImport {
        isFinished ? watchContent(files) : framedContent(files)
    }

    /// Apple Watch: the files become the screenshots after the ones the
    /// language has, or replace them when those are of another size.
    private func watchContent(_ files: [ScreenshotHandChosenFile]) -> DeviceCaptureImport {
        let size = files.lazy.compactMap(\.pixelSize).first(where: device.spec.accepts)
        let own = screenshots.watchSizesInUse(locale: locale.code).thisLanguage
        let replaces = size != nil && own.contains { $0 != size }
        var number = replaces ? 0 : own.count
        let rows = files.map { file -> DeviceCaptureFile in
            var row = DeviceCaptureFile(file: file, problem: DeviceCaptureProblem(file, on: device))
            guard row.isReady, let pixels = file.pixelSize else { return row }
            if number < DeviceSpec.capacity {
                number += 1
                row.number = number
            } else {
                row.problem = .noRoom(pixels)
            }
            return row
        }
        return DeviceCaptureImport(
            device: device, language: locale.name, files: rows, replacedCount: replaces ? own.count : 0,
            languagesToRedo: size.map { size in otherLanguages { $0 != size } } ?? []
        )
    }

    /// Add n Screenshots: into the language's set by hand, with Undo.
    private func addFinished(_ content: DeviceCaptureImport) async {
        isSaving = true
        defer { isSaving = false }
        let files = content.ready.compactMap { screenshots.saveHandFile($0.file) }
        step = nil
        guard !files.isEmpty else { return }
        let replaces = content.replacedCount > 0
        var added = 0
        await screenshots.editHand([locale.code], displayType: device.displayType, toast: { _ in Self.addedText(added) }, edit: { _, set in
            if replaces { set.deleteAll() }
            added = set.add(files)
            return added > 0
        })
        showPage()
    }

    // MARK: - Apple Vision Pro

    private func placements(_ files: [ScreenshotHandChosenFile]) -> [DeviceCapturePlacement?] {
        DeviceCapturePlacement.placements(for: files.map(\.fileName), screens: screenshots.document?.screens(on: device.displayType) ?? [])
    }

    /// Apple Vision Pro: each file with the caption it gets.
    private func framedContent(_ files: [ScreenshotHandChosenFile]) -> DeviceCaptureImport {
        let fitting = files.filter { DeviceCaptureProblem($0, on: device) == nil }
        let places = Dictionary(uniqueKeysWithValues: zip(fitting.map(\.id), placements(fitting)))
        let rows = files.map { file -> DeviceCaptureFile in
            var row = DeviceCaptureFile(file: file, problem: DeviceCaptureProblem(file, on: device))
            guard row.isReady, let size = file.pixelSize else { return row }
            if let place = places[file.id] ?? nil {
                row.caption = caption(at: place)?.headline
            } else {
                row.problem = .noRoom(size)
            }
            return row
        }
        return DeviceCaptureImport(device: device, language: locale.name, files: rows)
    }

    private func caption(at place: DeviceCapturePlacement) -> ScreenshotCaption? {
        screenshots.document?.captions.caption(locale: locale.code, slot: place.captionSlot).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// Continue: what Atlas makes of them, on the page.
    private func makeDraft(_ content: DeviceCaptureImport) {
        let files = content.ready.map(\.file)
        let items = zip(files, placements(files)).compactMap { file, place in
            place.map { place in
                let original = caption(at: place)
                return DeviceCaptureDraft.Item(file: file, placement: place, original: original, headline: original?.headline ?? "")
            }
        }
        draft = DeviceCaptureDraft(
            device: device, locale: locale, isPrimary: locale.code == screenshots.context.primaryLocale.code, items: items
        )
        step = nil
        screenshots.tab = .captures
    }

    /// The template in use, or the one the set starts with.
    var template: ScreenshotTemplate {
        screenshots.document?.template ?? .starter(.above, id: screenshots.app.id, title: screenshots.app.name)
    }

    /// The screenshot Atlas makes of an item with `headline` above it; nil
    /// without text, when the capture shows as it is.
    func preview(of item: DeviceCaptureDraft.Item, headline: String? = nil) -> SlotPreview? {
        guard let draft else { return nil }
        var item = item
        if let headline { item.headline = headline }
        guard let caption = draft.caption(for: item) else { return nil }
        let template = template
        let capture = ScreenshotCapture(
            id: item.id.uuidString, locale: draft.locale.code, displayType: device.displayType, slot: item.placement.screen, source: .folder,
            fileName: item.file.fileName, pixelSize: item.file.pixelSize ?? device.spec.mainSize
        )
        return SlotPreview.make(
            SlotPreview.Placement(
                template: template, locale: draft.locale, displayType: device.displayType,
                slot: min(item.placement.captionSlot, max(0, template.slots.count - 1))
            ),
            caption: caption, capture: ResolvedCapture(capture: capture, isInterfaceLocalized: true), engine: screenshots.layoutEngine,
            primaryLocaleName: screenshots.context.primaryLocale.name, ratings: screenshots.ratings
        )
    }

    /// Use n Screenshots: stores the captures and puts the screenshots in
    /// the set, with Undo.
    func useDraft(date: Date = .now) async {
        guard let draft, !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        var stored: [CaptureFile] = []
        for item in draft.items {
            do {
                try await stored.append(screenshots.services.storeCapture(item.file.data, for: screenshots.app))
            } catch {
                screenshots.notice = String(localized: "Couldn’t keep “\(item.file.fileName)”: \(error.localizedDescription)")
                return
            }
        }
        guard let before = screenshots.document else { return }
        let document = draft.applied(to: before, stored: stored, template: template, date: date)
        self.draft = nil
        await screenshots.commitHand(document, before: before, toast: Self.addedText(draft.items.count))
        showPage()
    }

    func discardDraft() {
        draft = nil
        captionItem = nil
    }

    // MARK: - After

    /// The language the screenshots went to, on its page.
    private func showPage() {
        screenshots.pageLocale = locale
        screenshots.pageShowsAll = false
        screenshots.viewState.device = device
        screenshots.showsLanguagePage = true
    }

    static func addedText(_ count: Int) -> String {
        count == 1
            ? String(localized: "Added 1 screenshot. Nothing is sent yet.", comment: "kind:toast · Import Captures")
            : String(localized: "Added \(count) screenshots. Nothing is sent yet.", comment: "kind:toast · Import Captures")
    }

    // MARK: - Words

    /// Under "Captures": "Pictures of Quiet Timer running on Apple Watch".
    var subtitle: String {
        String(localized: "Pictures of \(screenshots.app.name) running on \(device.spec.name)", comment: "kind:description · Captures")
    }

    /// Apple Watch has screenshots already: the page says they're in the
    /// set, not that there's nothing.
    private var hasScreenshots: Bool {
        isFinished && screenshots.deviceCount(locale: locale.code, device: device) > 0
    }

    /// The empty page's title and the toolbar's line.
    var emptyTitle: String {
        hasScreenshots
            ? String(localized: "No captures waiting", comment: "kind:empty-state · Captures, Apple Watch with screenshots in the set")
            : String(localized: "No captures yet", comment: "kind:empty-state · Captures")
    }

    /// The toolbar's line while the page shows: "No captures yet", "4
    /// captures".
    var toolbarText: String {
        guard let count = draft?.items.count else { return emptyTitle }
        return count == 1
            ? String(localized: "1 capture", comment: "kind:status")
            : String(localized: "\(count) captures", comment: "kind:status")
    }
}
