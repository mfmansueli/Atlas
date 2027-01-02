//
//  AutopilotRun+HowToCapture.swift
//  Atlas
//

import Foundation

/// `how` beside each device in `get_capture_plan`: what capturing it needs
/// more than the steps. In an app that isn't on iPhone, Mac, Apple Vision
/// Pro and Apple Watch stand on their own, so nothing there refers to it.
extension AutopilotRun {
    /// How `display` is captured in `plan`; nil when the steps are enough.
    /// Without a plan, as in an iPhone app's.
    static func howToCapture(_ display: ScreenshotDisplayType, in plan: AutopilotPlan? = nil) -> String? {
        switch display {
        case .watch: plan?.mainDisplay == .watch ? watchAloneHow : watchHow
        case .iPhoneDuo: iPhoneDuoHow
        case .iPad: iPadHow
        case .mac: plan?.capturesOnlyOnMac == true ? macAloneHow : macHow
        case .visionPro: visionHow(in: plan)
        default: nil
        }
    }

    private static let watchHow = """
    Pair the watch simulator with the iPhone one (xcrun simctl pair), launch the watch app in each locale and capture each of the \
    watch screens below. No captions: the capture is the screenshot.
    """

    /// An app only for Apple Watch: there's no iPhone app to install first.
    private static let watchAloneHow = """
    The app is only for Apple Watch, so there's no iPhone app to install: build the watch app's scheme for the watch simulator, \
    launch it there in each locale and capture each of the watch screens below. No captions: the capture is the screenshot.
    """

    private static let iPhoneDuoHow = """
    Use the iPhone Duo simulator (Xcode 27.1 or later). When this Mac has its runtime but no simulator yet, Atlas \
    makes it itself (simulator says making, and next_step waits meanwhile): don't report it, make it or boot it \
    yourself. Report it once with affectsDevice: true only when the runtime is missing (simulator needsRuntime). \
    Its set has open and closed screenshots (poses; each iPhone Duo target says which), and next_step gives the \
    closed ones first. Closed: next_step folds the Duo first (it \
    restarts an open one; its iPhoneDuo line says so), with the app on its 1398 × 2034 cover display, and a UI \
    test's own screenshot (XCUIScreen.main) is that display, so capture the closed ones like iPhone's, from the UI \
    tests' attachments or xcrun simctl io <udid> screenshot of the cover display. \
    Open: once only open ones are left, Atlas opens it itself (it presses Open in the Duo's window in Device \
    Hub), and it closes it again (by restarting it) if a closed one comes back. Don't open Device Hub, press anything \
    there, or shut down, reboot or erase the Duo yourself. Never change its displays with xcrun simctl io … \
    screenConfig, which crashes its SpringBoard on every start. Open, a UI test's screenshot is still the cover \
    display, and the test closes the app right after it, too soon for simctl, so for each UI test run for open \
    screens: call start_display_recording (it records the inner display), run the test on the simulator it names \
    with -resultBundlePath, then call finish_display_recording with that path. It gives each screenshot the test \
    attached as the inner display at that moment (2853 × 2007), with an upload ID for report_capture; the project \
    needs no change. An open screen you reach without a UI test (launch arguments), capture with xcrun simctl io \
    <udid> screenshot --display=<the 2007 × 2853 display's ID from xcrun simctl io <udid> enumerate>. If \
    start_display_recording says the Duo isn't open, or its inner display shows only a spinner, or SpringBoard \
    crashed and xcrun simctl launch hangs (stuck), report one problem with affectsDevice: true saying which, with \
    "Atlas opens iPhone Duo" as proposedFix, and go on with the other devices: next_step gives you its screens \
    again once it's ready.
    """

    /// MB Admin's UI tests never rotate, and the launched Claude Code can't
    /// change them: every iPad capture came out portrait and the run
    /// stopped for the person to edit their project.
    private static let iPadHow = """
    Landscape shows the app best: rotate with XCUIDevice.shared.orientation = .landscapeLeft before launching when the \
    UI tests already do, or when you can add it. When they can't rotate without changing the project, capture in \
    portrait: Atlas takes iPad either way up and lays the set out to match the captures, so a portrait \
    capture is not a problem; don't report it. iPad shows a split view's sidebar and detail side by side: \
    select an item before capturing, so the detail shows it and not a "select an item" placeholder.
    """

    /// The capture itself, the same beside an iPhone app's simulators and in
    /// a Mac app.
    private static let macCapture = """
    Run the app on this Mac itself, not a simulator: UI tests with -destination 'platform=macOS' (add \
    variant=Mac Catalyst for a Mac Catalyst target, or variant=Designed for iPad for an iPad app made for Mac). \
    Bring its window to the front at a size that shows the screen well on a 16:10 desktop, with other windows \
    out of the way, and capture the whole screen, menu bar included: XCUIScreen.main.screenshot() in a macOS UI \
    test, or screencapture -x <file>.png. Don't crop it to the window: Atlas puts the whole screen on a \
    MacBook in the template's layout.
    """

    private static let macHow = """
    \(macCapture) The simulatorSetup commands are for the simulators: on this Mac, don't \
    change the person's appearance, display settings, wallpaper or Dock. The language comes from the locale's \
    testArguments (or launchArguments), as on iPhone.
    """

    /// Every capture of the plan is the Mac's: no simulator to start, set up
    /// or shut down.
    private static let macAloneHow = """
    \(macCapture) This plan uses no simulator. Don't change the person's appearance, display settings, wallpaper or \
    Dock. The language comes from the locale's testArguments (or launchArguments). Run each xcodebuild in the foreground \
    and wait for it: nothing in the background, which stops when your turn ends and takes its captures with it.
    """

    /// Apple Vision Pro's windows: the set itself in an app without
    /// iPhone, iPad or Mac, else the moments of the set's screens.
    private static func visionHow(in plan: AutopilotPlan?) -> String {
        if let plan, plan.takesSetScreens(.visionPro) {
            return """
            Launch the app on the Apple Vision Pro simulator in each locale and capture each of the plan's screens in its window at the \
            default size, cropped to the window. Atlas puts each in a floating window under its caption.
            """
        }
        let source = plan?.mainDisplay ?? .iPhone
        return """
        Launch the app on the Apple Vision Pro simulator in each locale and capture each window below at its default size, cropped to \
        the window. Each is the same moment as its \(source == .iPhone ? "iPhone" : source.title) screen (sameMomentAs); Atlas puts \
        it in a window under that screen's caption.
        """
    }
}
