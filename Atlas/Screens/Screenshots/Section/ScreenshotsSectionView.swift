//
//  ScreenshotsSectionView.swift
//  Atlas
//

import SwiftUI

/// The Screenshots section of an app's workspace (⌘3): the App Store
/// preview with Autopilot above it, and the sets, template, captions and
/// captures one click away.
struct ScreenshotsSectionView: View {
    let app: StoreApp
    let services: any StorePageServices

    /// Every page's versions; nil in previews without the app's.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?
    @Environment(WorkspaceNavigator.self) private var navigator
    @State private var model: ScreenshotsSectionModel?
    /// The window's kept models; nil in previews without the main window.
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?

    var body: some View {
        Group {
            if let model = shownModel, model.app.id == app.id, let screenshots = model.screenshots {
                ScreenshotsView(viewModel: screenshots)
            } else if let message = model?.errorMessage, model?.app.id == app.id {
                ContentUnavailableView {
                    Label("Couldn’t load the screenshots", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") {
                        Task {
                            if let model { await load(model) }
                        }
                    }
                }
                .accessibilityIdentifier("screenshots.sectionError")
            } else {
                ScreenshotsSkeleton()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.content)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("workspace.screenshots")
        // Add Screenshots… in the toolbar: off until the sets are read.
        .reportsPageAction(pageActionState, for: .screenshots)
        .task(id: app.id) { await open() }
        .onChange(of: app.icon) { shownModel?.takeIcon(app.icon) }
        .onChange(of: navigator.refreshCount) {
            guard navigator.refreshes(.screenshots, of: app.id) else { return }
            Task {
                if let model { await load(model) }
            }
        }
        .onChange(of: navigator.intent) { handleIntent() }
        // Another page read the version since: Apple has it now, or it's
        // another one.
        // Screenshots chosen again while the page test shows: back to them.
        .onChange(of: navigator.sectionChosenAgainCount) {
            if navigator.section == .screenshots { model?.screenshots?.showsPageTest = false }
        }
        .onChange(of: versions?.contexts(for: app.id)) {
            Task {
                if let model, model.isBehindVersions { await load(model) }
            }
        }
    }

    /// Add Screenshots… in the toolbar, for this app's sets.
    private var pageActionState: WorkspacePageActionState {
        guard let model = shownModel, model.app.id == app.id, let screenshots = model.screenshots else { return .disabled(reason: nil) }
        return screenshots.pageActionState
    }

    /// The kept model before `open()` has run, so a section read ahead (or
    /// opened before) shows its content from the first frame, not a
    /// skeleton.
    private var shownModel: ScreenshotsSectionModel? {
        model ?? sectionModels?.keptModels(for: app.id)?.screenshots
    }

    private func open() async {
        let kept = sectionModels?.models(for: app.id)
        // Read ahead in the background: show what that read found.
        await kept?.finishWarming(.screenshots)
        guard !Task.isCancelled else { return }
        // The window keeps the model while other sections show: the sets,
        // renders and captures are there when the person comes back.
        if let model = kept?.screenshots, model.screenshots != nil {
            model.takeIcon(app.icon)
            self.model = model
            handleIntent()
            if kept?.needsLoad(.screenshots, refreshCount: navigator.refreshCount) == true { await load(model) }
            return
        }
        let model = ScreenshotsSectionModel(app: app, services: services, versions: versions)
        kept?.screenshots = model
        self.model = model
        handleIntent()
        await load(model)
        handleIntent()
    }

    /// Reads the version and notes when, so the kept model isn't read
    /// again until Refresh, a push or its age asks for it.
    private func load(_ model: ScreenshotsSectionModel) async {
        await Self.read(model, into: sectionModels?.models(for: app.id), refreshCount: navigator.refreshCount)
    }

    /// Reads the version and stamps `kept` when it worked, under the
    /// Refresh count the read started with. Read ahead (`includingSets`),
    /// it reads the saved document and the live sets too, which the page
    /// otherwise reads when it first shows.
    static func read(_ model: ScreenshotsSectionModel, into kept: AppSectionModels?, refreshCount: Int, includingSets: Bool = false) async {
        await model.load()
        guard !Task.isCancelled, let screenshots = model.screenshots, model.errorMessage == nil else { return }
        if includingSets, !screenshots.isLoaded, !screenshots.isLoading { await screenshots.load() }
        kept?.didLoad(.screenshots, refreshCount: refreshCount)
    }

    /// Show Screenshots (Review & Push's Show in Captions): the section
    /// is already open; the push hooks open Captions on the render.
    /// The toolbar's Autopilot actions open the guided run, once the page
    /// has loaded.
    private func handleIntent() {
        guard let intent = navigator.intent, navigator.requestedAppID.map({ $0 == app.id }) ?? true else { return }
        switch intent {
        case .showScreenshots:
            navigator.consume(intent)
            model?.screenshots?.showsPageTest = false
        case .showPageTest:
            guard let screenshots = model?.screenshots else { return }
            navigator.consume(intent)
            screenshots.openPageTest()
        case let .showScreenshotsLanguage(code, displayType):
            // The App Store preview's App Preview: its language's page on
            // its device, once the page has loaded.
            guard let screenshots = model?.screenshots else { return }
            navigator.consume(intent)
            screenshots.showsPageTest = false
            screenshots.pageShowsAll = false
            screenshots.pageLocale = StoreLocaleCatalog.locale(code: code)
            screenshots.displayType = displayType
            screenshots.showsLanguagePage = true
        case let .autopilot(action) where [.makeScreenshots, .makeAppPreview, .makeArtwork].contains(action):
            guard let screenshots = model?.screenshots else { return }
            navigator.consume(intent)
            guard !SampleGuide.stopsPictures() else { return }
            screenshots.showsPageTest = false
            // Apple has the version: the page says so, and what to do first.
            guard action == .makeArtwork || screenshots.canEditShots else {
                screenshots.showsLanguagePage = true
                return
            }
            screenshots.tab = .preview
            // Make Screenshots… makes everything the plan has.
            let part: GuidedReviewPart? = switch action {
            case .makeAppPreview: .appPreview
            case .makeArtwork: .artwork
            default: nil
            }
            screenshots.studio.openGuidedAutopilot(making: part)
        case .pageAction:
            // The toolbar's Add Screenshots…, once the sets are read.
            guard let screenshots = model?.screenshots, screenshots.isLoaded else { return }
            navigator.consume(intent)
            screenshots.showsPageTest = false
            screenshots.startPageAction()
        default:
            break
        }
    }
}
