//
//  ExtrasPushDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Review & Push for Autopilot's extras (`-AtlasDebugScene <id>`),
/// with a simulated App Store Connect behind the push:
///
/// - `shots-review-extras`: Lumen's screenshots, then its header, search
///   image and App Previews in every language; German's header can't go
///   (“−50%”).
/// - `shots-review-extras-only`: the same extras for an app with no
///   screenshot set (a run that made only extras): nothing else waits.
/// - `shots-ppo`: “Test with Product Page Optimization…” on the header,
///   with the Outcome variant rendered and checked.
/// - `shots-ppo-export`: the same test where the treatment won't take the
///   artwork, so both variants are exported with the steps.
/// - `shots-ppo-asking`: the search results test asking for the Outcome
///   variant, the pretend Claude Code (`ClaudeCodeDebugScenes`) working on
///   it after reading what to change.
/// - `shots-extras-pushing`: the extras pushing slowly as soon as it opens,
///   Apple taking a few checks to process each file, so the next uploads
///   while the ones before it process.
/// - `asset-library`: the App Asset Library sheet on its own, with files on
///   a page, leftovers from earlier pushes, a failed and an unfinished one.
/// - `shots-ppo-proposed`: Review & Push with the header test Claude Code
///   proposed over MCP (`propose_page_test`) waiting on its card, the
///   variant rendered.
/// - `shots-ppo-proposed-sheet`: the same proposal opened in “Test with
///   Product Page Optimization…”, prefilled with its name, traffic and why.
enum ExtrasPushDebugScenes {
    static let ids = [
        "shots-review-extras", "shots-review-extras-only", "shots-ppo", "shots-ppo-export", "shots-ppo-asking", "shots-extras-pushing", "asset-library",
        "shots-ppo-proposed", "shots-ppo-proposed-sheet",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "shots-review-extras":
            scene(script: DebugExtrasScript(), variant: false)
        case "shots-review-extras-only":
            scene(script: DebugExtrasScript(), variant: false, onlyExtras: true)
        case "shots-ppo":
            scene(script: DebugExtrasScript(opensTest: .header), variant: true)
        case "shots-ppo-asking":
            scene(script: DebugExtrasScript(opensTest: .searchResults, asksVariant: true), variant: false)
        case "asset-library":
            AnyView(AssetLibrarySheet(model: AssetLibraryModel(appID: StudioDebugRuns.appID, appName: "Lumen Journal", manager: DebugAssetLibraryFiles())))
        case "shots-extras-pushing":
            // Slow, and Apple takes a few checks: uploads go on while it processes.
            scene(script: DebugExtrasScript(delay: .milliseconds(700), processingChecks: 2, pushesExtras: true), variant: false)
        case "shots-ppo-export":
            scene(script: DebugExtrasScript(delay: .milliseconds(20), refusesTreatmentArtwork: true, opensTest: .header, createsTest: true), variant: true)
        case "shots-ppo-proposed":
            scene(script: DebugExtrasScript(), variant: true, proposesTest: true)
        case "shots-ppo-proposed-sheet":
            scene(script: DebugExtrasScript(opensTest: .header, opensProposal: true), variant: true, proposesTest: true)
        default:
            nil
        }
    }

    @MainActor
    private static func scene(script: DebugExtrasScript, variant: Bool, onlyExtras: Bool = false, proposesTest: Bool = false) -> AnyView {
        let run = StudioDebugExtras.run(.ready)
        let center = AutopilotCenter()
        center.holdsStages = true
        center.now = { StudioDebugRuns.date(day: 31, month: 10, hour: 15, minute: 10) }
        center.install(run)
        let base = SampleScreenshotsServices()
        base.autopilot = center
        let extras = ExtrasPushDebugData.extras(for: run, variant: variant, proposesTest: proposesTest)
        if let extras { ExtrasPushDebugData.writeFiles(for: run, extras: extras, fonts: base.fonts) }
        base.documentChange = { document in
            document.extras = extras
            if onlyExtras { document.history = nil }
        }
        let push = DebugScreenshotPushServices(images: DebugScreenshotImages(fonts: base.fonts), extrasScript: script)
        var storePage = SampleStorePageServices()
        storePage.screenshots = DebugPushingScreenshotsServices(base: base, push: push)
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: [], presentedSheet: .review))
    }
}
#endif
