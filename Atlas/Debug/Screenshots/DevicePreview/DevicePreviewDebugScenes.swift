//
//  DevicePreviewDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The App Store preview of an app that isn't on iPhone (board 116), as
/// DEBUG scenes (`-AtlasDebugScene <id>`): Lumen Journal as an app only for
/// Apple Watch, the Mac or Apple Vision Pro, in English (U.S.).
///
/// - `wv-shots`, `wv-big`: Apple Watch, every screenshot live; with Show
///   Larger.
/// - `wv-none`: Apple Watch without screenshots.
/// - `wv-wait`, `wv-waitn`: two screenshots and the subtitle wait in Review
///   & Push; After the Push, and Now.
/// - `wv-mac`: the Mac, every screenshot live.
/// - `wv-macw`, `wv-macn`: screenshot 2 has a new caption; After the Push,
///   and Now.
/// - `wv-vis`: Apple Vision Pro, every screenshot live.
/// - `wv-page0`, `wv-pagen`: the page behind, without screenshots and with
///   the two that wait; Preview closed.
enum DevicePreviewDebugScenes {
    static let ids: [String] = [
        "wv-shots", "wv-big", "wv-none", "wv-wait", "wv-waitn", "wv-mac", "wv-macw", "wv-macn", "wv-vis", "wv-page0", "wv-pagen",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        ScreenshotsPreviewSheet.debugSide = ["wv-waitn", "wv-macn"].contains(id) ? .now : .after
        ScreenshotsPreviewSheet.debugIsLarger = id == "wv-big"
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots(for: id)
        var services = WorkspaceServices.debug
        services.storePage = FamilyDebugStorePageServices(family: family(of: id), base: storePage)
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: pendingChanges(for: id)))
    }

    static func family(of id: String) -> AppScreenshotFamily {
        switch id {
        case "wv-mac", "wv-macw", "wv-macn": .mac
        case "wv-vis": .vision
        default: .watch
        }
    }

    /// The subtitle of the scenes where something waits on Apple Watch.
    static func pendingChanges(for id: String) -> [PendingChange] {
        guard waits(id), family(of: id) == .watch else { return [] }
        var listing = StorePageSampleData.fetchedListing
        listing.edit(.subtitle, in: .englishUS, to: "A minute on your wrist")
        return SampleStorePageContent.pendingChanges(for: listing)
    }

    private static func waits(_ id: String) -> Bool { ["wv-wait", "wv-waitn", "wv-pagen", "wv-macw", "wv-macn"].contains(id) }

    /// The scene's sets, and what it opens on the page.
    @MainActor
    static func screenshots(for id: String) -> SampleScreenshotsServices {
        let display = family(of: id).mainDisplay
        let isEmpty = id == "wv-none" || id == "wv-page0"
        let screenshots = SampleScreenshotsServices(
            scenario: isEmpty ? .noCaptures : .everyDevice,
            opening: ScreenshotsSampleOpening { model in
                model.viewState.kind = .screenshots
                model.pageShowsAll = false
                if !isEmpty { await push(model, on: display, except: waits(id) ? changedSlots(on: display) : []) }
                model.viewState.isPreviewPresented = !id.hasPrefix("wv-page")
            },
            documentCenter: ScreenshotsDocumentCenter()
        )
        screenshots.opensLanguagePage = true
        screenshots.drawsPushedLiveSets = true
        screenshots.live = isEmpty ? LiveScreenshots() : live(on: display, isWaiting: waits(id))
        if !isEmpty { screenshots.documentChange = { keep(display, in: &$0) } }
        return screenshots
    }

    // MARK: - The set

    /// The first two Apple Watch screenshots, or the Mac's second one.
    private static func changedSlots(on display: ScreenshotDisplayType) -> [Int] {
        display == .watch ? [0, 1] : [1]
    }

    /// The sample document with captures on `display` only.
    private static func keep(_ display: ScreenshotDisplayType, in document: inout ScreenshotsDocument) {
        if display == .mac { SampleEveryDevice.addMac(to: &document, locales: ScreenshotsSampleData.scope) }
        document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.displayType == display })
        document.pushed = []
        document.proposals = []
    }

    /// Every language's set on `display`. While two wait on Apple Watch, the
    /// two they replace are in the other order.
    private static func live(on display: ScreenshotDisplayType, isWaiting: Bool) -> LiveScreenshots {
        let count = switch display {
        case .watch: SampleEveryDevice.watchScreens.count
        case .visionPro: SampleEveryDevice.visionWindows.count
        default: ScreenshotsSampleData.slotNames.count
        }
        return LiveScreenshots(screenshotSets: ScreenshotsSampleData.scope.map { locale in
            let screenshots = (0..<count).map { slot in
                let shown = display == .watch && isWaiting && slot < 2 ? 1 - slot : slot
                return LiveScreenshot(
                    id: display == .watch ? "watch|\(locale)|\(shown)" : "live|\(locale)|\(display.rawValue)|\(shown)",
                    fileName: "", checksum: "device-preview-\(locale)-\(shown)"
                )
            }
            return LiveScreenshotSet(id: "set|\(locale)|\(display.rawValue)", locale: locale, displayType: display, screenshots: screenshots)
        })
    }

    /// Marks the set's renders as the ones Atlas pushed, all but `slots`.
    /// On the Mac the one left out was pushed too, with its old caption.
    @MainActor
    private static func push(_ model: ScreenshotsViewModel, on display: ScreenshotDisplayType, except slots: [Int]) async {
        guard var document = model.document else { return }
        for locale in ScreenshotsSampleData.scope {
            for cell in model.handPageItems(locale: locale, displayType: display).map(\.cell) {
                guard case let .render(job) = cell.image, let checksum = cell.live?.checksum, display != .watch || !slots.contains(cell.key.slot)
                else { continue }
                document.pushed.append(PushedRender(cell: cell.key, renderKey: job.key, checksum: checksum, date: pushDate))
            }
        }
        if display == .mac {
            for slot in slots {
                document.captions.setCaption(ScreenshotCaption(headline: "Your week, on one page"), locale: "en-US", slot: slot)
            }
        }
        await model.commit(document)
    }

    /// After the sample's captures, so nothing but the caption is newer.
    private static var pushDate: Date { ScreenshotsSampleData.date(month: 10, day: 28) }
}
#endif
