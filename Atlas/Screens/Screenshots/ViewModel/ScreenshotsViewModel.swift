//
//  ScreenshotsViewModel.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Observation

/// Screenshots: the app's screenshot document and what's live,
/// turned into the Sets matrix (built off the main actor), the render
/// queue that fills it, and the bar, banner, viewer and scope sheet around
/// it. Which version they go with is in `+Version`.
@MainActor
@Observable
final class ScreenshotsViewModel {
    /// Kept while other sections show, so the section hands it the icon
    /// that arrives after it was made (`takeIcon`).
    private(set) var app: StoreApp
    let services: any ScreenshotsServices
    let renderQueue: ScreenshotRenderQueue
    /// Capture images for the editors' live previews.
    let captureImages: CaptureImageStore
    private(set) var context: ScreenshotsContext
    /// Every App Store locale, in App Store Connect's order.
    let locales: [StoreLocale]
    /// Every page's versions; nil in previews without the app's.
    let versions: StoreVersionStore?

    // MARK: - Loaded state

    private(set) var document: ScreenshotsDocument?
    private(set) var live = LiveScreenshots()
    private(set) var matrix: ScreenshotMatrix = .empty
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// The gallery cards' previews, once rendered.
    var starterPreviews: [StarterPreview] = []
    /// The gallery's style filter; nil shows every template.
    var galleryStyle: TemplateStarter.Style?
    /// The fonts templates can use, with fonts uploaded since launch.
    private(set) var fonts: ScreenshotFontCatalog
    /// The App Store ratings the template's laurels and badges are checked
    /// against, looked up once per country.
    private(set) var ratings: StoreRatings = .unchecked
    @ObservationIgnored private var ratingCountriesAsked: Set<String> = []
    /// The lookup in flight, if any; tests wait for it.
    @ObservationIgnored private(set) var ratingsTask: Task<Void, Never>?
    /// The app's 5-star App Store reviews a Reviews slot quotes, looked up
    /// once per country.
    private(set) var reviews: StoreReviews = .none
    @ObservationIgnored private var reviewCountriesAsked: Set<String> = []
    /// The reviews lookup in flight, if any; tests wait for it.
    @ObservationIgnored private(set) var reviewsTask: Task<Void, Never>?

    /// Lays renders out with the fonts, ratings and reviews known so far.
    var layoutEngine: ScreenshotLayoutEngine {
        ScreenshotLayoutEngine(catalog: fonts, ratings: ratings, reviews: reviews)
    }

    // MARK: - Editors

    /// The Template tab.
    @ObservationIgnored lazy var templateEditor = TemplateEditorViewModel(screenshots: self)
    /// The Captions tab.
    @ObservationIgnored lazy var captions = CaptionsViewModel(screenshots: self)
    /// The Captures tab: imports and coverage.
    @ObservationIgnored lazy var captures = CapturesViewModel(screenshots: self)
    /// Import Captures… for an app on Apple Watch or Apple Vision Pro.
    @ObservationIgnored lazy var deviceCaptures = DeviceCapturesViewModel(screenshots: self)
    /// The Preview tab: the App Store preview and Screenshot Autopilot.
    @ObservationIgnored lazy var studio = ScreenshotStudioModel(screenshots: self)

    // MARK: - Navigation

    /// The view under the language page; picking one leaves the language
    /// page.
    var tab: ScreenshotsTab = .sets {
        didSet { showsLanguagePage = false }
    }

    /// The language page (one language large, or All Languages) instead of
    /// the tab views.
    var showsLanguagePage = false
    /// Where the person is on the page (board 93A): language, Screenshots
    /// or Header and Search, device, Preview and the picked screenshot. It
    /// starts on the app's own device: iPhone, or Mac for an app only there.
    var viewState: ScreenshotsViewState {
        didSet { if viewState.displayType != oldValue.displayType { renderVisibleCells() } }
    }

    /// The language the language page shows; nil is the primary one.
    var pageLocale: StoreLocale? {
        get { viewState.locale }
        set { viewState.locale = newValue }
    }

    /// All Languages instead of one.
    var pageShowsAll: Bool {
        get { viewState.showsAllLanguages }
        set { viewState.showsAllLanguages = newValue }
    }

    /// The page test's page, over everything else (board 122).
    var showsPageTest = false
    /// Made the first time it opens, then kept: what's being prepared is
    /// there when the person comes back.
    var pageTest: PageTestModel?

    /// The language page with the suggested captions on the screenshots.
    var showsSuggestedCaptions = true
    var isAcceptAllCaptionsPresented = false
    /// After accepting or dismissing captions on the language page.
    var captionToast: ToastMessage?
    /// The screenshot picked on the language page.
    var handSelection: ScreenshotHandSelection? {
        get { viewState.selection }
        set { viewState.selection = newValue }
    }

    /// Replace, Delete, Delete All, Add or Import a Folder.
    var handSheet: ScreenshotHandSheet?
    /// The Apple Watch size chosen for the app, while its captures are being
    /// imported: the importer takes only it, in place of what's there.
    var watchSizeToImport: PixelSize?
    /// Goes up with every change made by hand, so Review & Push re-reads
    /// the plan and the toolbar's "N not pushed" follows.
    var handRevision = 0
    @ObservationIgnored var captionUndo: (() async -> Void)?
    /// Kept screenshots a restore queued, shown as not pushed.
    @ObservationIgnored let restoredShots: ScreenshotRestoredShots
    /// The set in view: the device menu's display type. Setting it keeps
    /// iPhone Duo's display in view, else picks the inner one; iPhone or iPad
    /// gives way to the app's own device when it isn't on them.
    var displayType: ScreenshotDisplayType {
        get { viewState.displayType }
        set { viewState.device = DeviceSpec.Device(displayType: shownDisplay(newValue), keeping: viewState.device) }
    }

    var thumbnailSize: ThumbnailSize = .medium
    var showsFallbackRows = false
    var viewer: ScreenshotViewerTarget?
    var scopeDraft: LocaleScopeDraft?
    /// Something to say after an action.
    var notice: String?
    /// Why chosen App Previews can't go in the set, each with its fix.
    var appPreviewProblems: [String] = []
    /// Each language's live header and search artwork, once read
    /// (`ScreenshotsViewModel+StoreArtwork`).
    var liveArtwork = LiveStoreArtworkSet()
    /// Header and Search's "Use the … Artwork in Other Languages" sheet
    /// while it's open (`ScreenshotsViewModel+StoreArtworkCopy`).
    var artworkCopy: StoreArtworkCopyDraft?
    /// The version's store texts, for the page's On the App Store preview;
    /// nil until the section has read them.
    var storeContent: StorePageContent?

    init(
        app: StoreApp, services: any ScreenshotsServices, context: ScreenshotsContext, locales: [StoreLocale] = StoreLocaleCatalog.all,
        versions: StoreVersionStore? = nil
    ) {
        self.app = app
        self.services = services
        self.context = context
        self.locales = locales
        self.versions = versions
        viewState = ScreenshotsViewState(device: context.family.mainDevice)
        fonts = services.fonts
        let restoredShots = ScreenshotRestoredShots(appID: app.id, services: services)
        self.restoredShots = restoredShots
        renderQueue = ScreenshotRenderQueue(
            cache: ScreenshotRenderCache(directory: services.renderCacheDirectory),
            holdCount: services.renderHoldCount,
            captureImage: { [services, app] capture, width in await services.captureImage(capture, for: app, pixelWidth: width) },
            liveImage: { [services] screenshot, width in await services.liveImage(screenshot, pixelWidth: width) },
            handImage: { [services, app] file, width in
                if restoredShots.isRestored(file) { return await restoredShots.image(for: file, pixelWidth: width) }
                let folder = services.handFiles
                return await Task.detached(priority: .userInitiated) { folder.image(for: file, appID: app.id, pixelWidth: width) }.value
            }
        )
        captureImages = CaptureImageStore { [services, app] capture, width in
            await services.captureImage(capture, for: app, pixelWidth: width)
        }
        // A proposal an assistant sends, or one accepted in the Proposals
        // sheet, arrives as a saved document.
        services.documentCenter?.observe(app.id, owner: self) { [weak self] document in
            Task { await self?.adopt(document) }
        }
    }

    /// The app's icon once it's known: a model made (or read ahead) before
    /// the icons arrived would otherwise draw its letter on the App Store
    /// preview for good.
    func takeIcon(_ icon: AppIcon?) {
        guard let icon, app.icon != icon else { return }
        app.icon = icon
        pageTest?.app = app
    }

    // MARK: - Loading

    /// Reads the document and the live sets, then builds the matrix.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let document = try await services.loadDocument(for: app, primaryLocale: context.primaryLocale)
            self.document = document
            errorMessage = nil
            live = try await services.liveScreenshots(for: app, context: context)
        } catch {
            errorMessage = AppleErrorCopy(String(localized: "Screenshots didn’t load.", comment: "kind:error"), error: error).text
        }
        await rebuild()
    }

    /// The Store Page loaded another version. Reloads only once the view
    /// has loaded; until then the first load picks the new context up. The
    /// device in view stays, unless it's the one the page started on or one
    /// the app no longer has.
    func update(context: ScreenshotsContext) async {
        guard context != self.context else { return }
        let isOnStart = viewState.device == self.context.family.mainDevice
        self.context = context
        if isOnStart { viewState.device = context.family.mainDevice }
        if isLoaded { await load() }
        leaveMissingDevice()
    }

    var isLoaded: Bool { document != nil }

    /// Builds the matrix from the current document off the main actor,
    /// then queues the renders the current display type shows.
    func rebuild() async {
        guard let document = document?.followingCopies(in: live) else { return }
        if self.document != document { self.document = document }
        let shown = restoredShots.showing(in: document, live: live, context: context, locales: locales)
        let snapshot = ScreenshotsSnapshot(
            document: shown, live: live, primaryLocale: context.primaryLocale, locales: locales,
            version: context.version, fonts: fonts, ratings: ratings, reviews: reviews, family: context.family
        )
        matrix = await Task.detached(priority: .userInitiated) {
            ScreenshotMatrixBuilder().build(snapshot)
        }.value
        renderVisibleCells()
        lookUpRatings(for: document.template)
        lookUpReviews(for: document.template)
        if document.template == nil, !document.captures.isEmpty { await renderStarterPreviews() }
    }

    /// Looks up the App Store rating in the countries a laurel or badge of
    /// `template` (saved, or the editor's draft) shows in and nobody asked
    /// about yet, then rebuilds with them.
    func lookUpRatings(for template: ScreenshotTemplate?) {
        guard let template, let scope = document?.scope else { return }
        let countries = template.ratingCountries(scope: scope, locales: locales).subtracting(ratingCountriesAsked)
        guard !countries.isEmpty else { return }
        ratingCountriesAsked.formUnion(countries)
        ratingsTask = Task { [services, app] in
            let found = await services.storeRatings(for: app, countries: countries)
            guard !found.checked.isEmpty else { return }
            ratings = ratings.merging(found)
            await rebuild()
        }
    }

    /// Looks up the 5-star App Store reviews in the countries a Reviews
    /// slot of `template` shows in (and the primary language's, which fills
    /// in) that nobody asked about yet, then rebuilds with them.
    func lookUpReviews(for template: ScreenshotTemplate?) {
        guard let template, template.showsReviews, let scope = document?.scope else { return }
        let primary = context.primaryLocale.regionCode.uppercased()
        let wanted = Set(locales.filter { scope.contains($0.code) }.map { $0.regionCode.uppercased() } + [primary])
        let countries = wanted.subtracting(reviewCountriesAsked)
        guard !countries.isEmpty else { return }
        reviewCountriesAsked.formUnion(countries)
        reviewsTask = Task { [services, app] in
            var found = await services.storeReviews(for: app, countries: countries)
            found.primaryCountry = primary
            guard !found.checked.isEmpty else { return }
            reviews = reviews.merging(found)
            await rebuild()
        }
    }

    /// Upload Font…: registers the file and adds its family to the fonts
    /// templates can use. Returns the family.
    func uploadFont(from url: URL) async throws -> String {
        let family = try await services.uploadFont(from: url)
        if !fonts.uploaded.contains(family) { fonts.uploaded.append(family) }
        return family
    }

    /// A document saved elsewhere (the Proposals sheet, an assistant's
    /// tool): shown from now on.
    func adopt(_ document: ScreenshotsDocument) async {
        guard isLoaded, document != self.document else { return }
        self.document = document
        await rebuild()
    }

    /// Reads the document again (Autopilot saved a new template version)
    /// and shows it.
    func reloadDocument() async {
        guard isLoaded, let document = try? await services.loadDocument(for: app, primaryLocale: context.primaryLocale) else { return }
        await adopt(document)
    }

    /// Saves the document and rebuilds. Returns the platforms whose next
    /// version this started: the first change to a live app's screenshots
    /// does (`undoNextVersions(started:)` for Undo).
    @discardableResult
    func commit(_ document: ScreenshotsDocument) async -> [String] {
        let before = self.document
        self.document = document
        do {
            try await services.saveDocument(document, for: app)
        } catch {
            notice = String(localized: "Couldn’t save the screenshot settings: \(error.localizedDescription)")
        }
        await rebuild()
        guard let before, document.shotsDiffer(from: before) else { return [] }
        return startNextVersionsForPendingShots()
    }

    /// Queues the current display type's renders, primary locale first, and
    /// loads the live images its other rows show.
    func renderVisibleCells() {
        let jobs = matrix.renderJobs.filter { $0.layout.canvas.display == displayType }
        renderQueue.render(jobs, pixelWidth: ThumbnailSize.renderPixelWidth(for: displayType))
        let liveShots = matrix.cells.values.compactMap { cell -> LiveScreenshot? in
            guard cell.key.displayType == displayType, case let .live(shot) = cell.image else { return nil }
            return shot
        }
        renderQueue.loadLive(liveShots, pixelWidth: ThumbnailSize.renderPixelWidth(for: displayType))
        let handFiles = (matrix.cells.values.map(\.image) + matrix.handRows.values.flatMap { $0.map(\.image) }).compactMap { image -> ScreenshotHandFile? in
            if case let .hand(file) = image { return file }
            return nil
        }
        renderQueue.loadHand(handFiles, pixelWidth: ThumbnailSize.renderPixelWidth(for: .iPhone))
        let ghostLive = matrix.handRows.values.flatMap(\.self).compactMap { cell -> LiveScreenshot? in
            guard cell.key.displayType == displayType, case let .live(shot) = cell.image else { return nil }
            return shot
        }
        renderQueue.loadLive(ghostLive, pixelWidth: ThumbnailSize.renderPixelWidth(for: displayType))
        let ghostJobs = matrix.handRows.values.flatMap(\.self).filter { $0.state == .willBeDeleted }.compactMap(\.image.renderJob)
        let shownGhostJobs = ghostJobs.filter { $0.layout.canvas.display == displayType }
        if !shownGhostJobs.isEmpty {
            renderQueue.render(jobs + shownGhostJobs, pixelWidth: ThumbnailSize.renderPixelWidth(for: displayType))
        }
    }

    // MARK: - Bar

    var hasCaptures: Bool { !(document?.captures.isEmpty ?? true) }
    var hasTemplate: Bool { document?.template != nil }

    /// "12 of 50 locales localized".
    var scopeTitle: String {
        let count = hasCaptures ? (document?.scope.count ?? 1) : 1
        return String(localized: "\(count) of \(locales.count) locales localized")
    }

    /// "40 not pushed · 2 checks failed · both display types".
    var statusText: String {
        guard hasCaptures else { return String(localized: "No captures yet") }
        guard hasTemplate else { return String(localized: "No template yet") }
        var parts = [String(localized: "\(matrix.pendingCount) not pushed")]
        let failed = matrix.failedCells.count
        if failed == 1 { parts.append(String(localized: "1 check failed")) }
        if failed > 1 { parts.append(String(localized: "\(failed) checks failed")) }
        if context.family.hasIPhoneAndIPad { parts.append(String(localized: "both display types")) }
        return parts.joined(separator: " · ")
    }

    /// The red count on Captions: captions that overflow on this display
    /// type.
    var overflowingCaptions: Int {
        matrix.overflowingCaptionCount(on: displayType)
    }

    /// S / M / L shows once there's a matrix to size.
    var showsThumbnailSizes: Bool { tab == .sets && hasCaptures && hasTemplate }

    /// Why each display type templates don't render is left out. None for an
    /// app on one device: the notes compare with iPhone and iPad.
    var otherDisplayTypeNotes: [(ScreenshotDisplayType, String)] {
        guard context.family.hasIPhoneAndIPad else { return [] }
        let notes = services.otherDisplayTypeNotes(for: app)
        let rendered = renderedDisplays
        return ScreenshotDisplayType.allCases.filter { !rendered.contains($0) }.compactMap { type in notes[type].map { (type, $0) } }
    }

    /// The canvas size a display type renders at, for the display menu.
    func pixelSize(for display: ScreenshotDisplayType) -> PixelSize {
        let orientation = document?.template?.canvas.orientation(for: display) ?? (display.isTablet || display.isAlwaysLandscape ? .landscape : .portrait)
        return ScreenshotCanvas(display: display, orientation: orientation).pixelSize
    }

    // MARK: - Banner

    /// Renders failing their checks, over the Sets matrix. Not while Apple
    /// has the version: nothing goes in it then, and its bar is there.
    var banner: ScreenshotsBannerContent? {
        guard tab == .sets, canEditShots, hasTemplate, let first = matrix.failedCells.first else { return nil }
        let count = matrix.failedCells.count
        let title = count == 1 ? String(localized: "1 render fails its check.") : String(localized: "\(count) renders fail their checks.")
        let name = locale(code: first.key.locale)?.name ?? first.key.locale
        let reason = first.firstFailure?.shortReason ?? first.state.title
        let message = String(localized: "First: \(name), slot \(first.key.slot + 1) · \(reason). They stay out of Review & Push until they pass.")
        return ScreenshotsBannerContent(title: title, message: message, first: first.key)
    }

    func locale(code: String) -> StoreLocale? {
        locales.first { $0.code == code } ?? StoreLocaleCatalog.locale(code: code)
    }
}
