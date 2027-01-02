//
//  LandscapeDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 119, README-DS §34: templates, looks and What to Make for a Mac
/// or Apple Vision Pro app, as DEBUG scenes (`-AtlasDebugScene <id>`) with
/// Lumen Journal's example set. Nothing is asked of Apple.
///
/// - `gl-mac`: Templates for Mac, Caption above window in use.
/// - `gl-sel`: the same after Use This Template on Bold Stack.
/// - `gl-vision` (the board's `ic-vgl`): Templates for Apple Vision Pro.
/// - `gl-example`: Templates for Mac before the app has Mac captures: the
///   set has only iPhone's.
/// - `gl-first`: the page before the set has a template.
/// - `wm-one`, `wm-vision`: What to Make with one thing to make.
/// - `lk-captures`: the Captures step, its screens open.
/// - `lk-mac`, `lk-vision`: Look, the set's look chosen.
/// - `lk-bold`, `lk-cine`: Look, Bold Stack and Cinema chosen.
/// - `lk-example`: Look before the app has Mac captures.
enum LandscapeDebugScenes {
    static let ids = [
        "gl-mac", "gl-sel", "gl-vision", "gl-example", "gl-first", "wm-one", "wm-vision",
        "lk-captures", "lk-mac", "lk-bold", "lk-cine", "lk-vision", "lk-example",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "gl-mac": gallery(.mac)
        case "gl-sel": gallery(.mac, inUse: .boldStack)
        case "gl-vision": gallery(.vision)
        case "gl-example": gallery(.mac, captures: .iPhone)
        case "gl-first": scene(.mac, documentChange: { $0.history = nil })
        case "wm-one": setup(.mac, step: .make)
        case "wm-vision": setup(.vision, step: .make)
        case "lk-captures": setup(.mac, step: .captures) { $0.guided.showsScreens = true }
        case "lk-mac": setup(.mac, step: .look)
        case "lk-bold": setup(.mac, step: .look) { $0.chooseLook(.starter(.boldStack)) }
        case "lk-cine": setup(.mac, step: .look) { $0.chooseLook(.starter(.cinema)) }
        case "lk-vision": setup(.vision, step: .look)
        case "lk-example": setup(.mac, step: .look, captures: .iPhone)
        default: nil
        }
    }

    @MainActor
    private static func gallery(_ family: AppScreenshotFamily, inUse: TemplateStarter? = nil, captures: ScreenshotDisplayType? = nil) -> AnyView {
        scene(family, captures: captures, opening: { model in
            if let inUse { await model.chooseStarter(inUse) }
            model.openTemplateEditor(at: LocaleSlot(locale: "en-US", slot: 0))
            model.templateEditor.isStarterSheetPresented = true
        })
    }

    @MainActor
    private static func setup(
        _ family: AppScreenshotFamily, step: LandscapeSetupStep, captures: ScreenshotDisplayType? = nil,
        change: @escaping @MainActor (ScreenshotStudioModel) -> Void = { _ in }
    ) -> AnyView {
        scene(family, tab: .preview, captures: captures, opening: { model in
            model.studio.runGuidedAutopilot()
            model.studio.prepareLandscapeLook(on: family.mainDisplay)
            model.studio.guided.setupStep = step.guidedStep
            change(model.studio)
        })
    }

    @MainActor
    private static func scene(
        _ family: AppScreenshotFamily, tab: ScreenshotsTab = .sets, captures: ScreenshotDisplayType? = nil,
        documentChange: (@Sendable (inout ScreenshotsDocument) -> Void)? = nil,
        opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void = { _ in }
    ) -> AnyView {
        let display = family.mainDisplay
        // The device's own, unless the scene shows a set without them.
        let captured = captures ?? display
        let center = AutopilotCenter()
        center.holdsStages = true
        let screenshots = SampleScreenshotsServices(
            scenario: .everyDevice, opening: ScreenshotsSampleOpening { model in await opening(model) }, documentCenter: ScreenshotsDocumentCenter()
        )
        screenshots.initialTab = tab
        screenshots.live = LiveScreenshots()
        screenshots.autopilot = center
        screenshots.documentChange = { document in
            if display == .mac { SampleEveryDevice.addMac(to: &document, locales: ScreenshotsSampleData.scope) }
            document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.displayType == captured })
            document.pushed = []
            document.proposals = []
            documentChange?(&document)
        }
        var storePage = SampleStorePageServices()
        storePage.screenshots = screenshots
        var services = WorkspaceServices.debug
        services.storePage = FamilyDebugStorePageServices(family: family, base: storePage)
        let main = DebugMainScene(services: services, section: .screenshots, pendingChanges: [])
        return AnyView(main.modifier(StudioDebugAssistants(state: .paired)))
    }
}
#endif
