//
//  AutopilotRun+MCP.swift
//  Atlas
//

import Foundation

extension AutopilotRun {
    /// `get_capture_plan`'s result. `bundleID` is the app's, for granting
    /// its permissions.
    func mcpPlan(appName: String, bundleID: String, port: UInt16) -> JSONValue {
        let upload = MCPEndpoint.autopilotUploadURL(port: port, token: uploadToken)
        let screens = plan.screens.enumerated().map { mcpScreen($0.element, slot: $0.offset + 1) }
        let devices: [JSONValue] = mcpDisplays.map { display in
            var device: [String: JSONValue] = [
                "displayType": .string(display.mcpValue),
                "simulatorName": .string(display == .mac ? String(localized: "This Mac (no simulator)") : display.deviceName),
                "pixelSize": .string(Self.capturePixelSize(display)),
                "orientation": .string(Self.orientation(display)),
            ]
            if !plan.takesSetScreens(display) {
                device["screens"] = .array(plan.screens(on: display).enumerated().map { index, screen in
                    var item: [String: JSONValue] = [
                        "id": .string(screen.id), "slot": .int(index + 1), "name": .string(screen.name), "steps": .string(screen.steps),
                    ]
                    if let source = screen.sourceScreenID { item["sameMomentAs"] = .string(source) }
                    return .object(item)
                })
            }
            if display == .iPhoneDuo { device["poses"] = mcpDuoPoses }
            if let how = Self.howToCapture(display, in: plan) { device["how"] = .string(how) }
            return .object(device)
        }
        // Each locale's own language (`zh-Hant` and `pt-PT` aren't `zh`
        // and `pt`) and its App Store country's formats.
        let newCodes = Set(plan.addedLocaleCodes)
        let locales: [JSONValue] = mcpLocales.map { code in
            var locale: [String: JSONValue] = [
                "locale": .string(code),
                "launchArguments": .string(StoreLocale.simulatorLaunchArguments(for: code)),
                "testArguments": .string(StoreLocale.xcodebuildTestArguments(for: code)),
            ]
            if newCodes.contains(code) { locale["notOnAppStoreYet"] = true }
            return .object(locale)
        }
        var json: [String: JSONValue] = [
            "run": .string(id),
            "app": .string(appName),
            "version": .string(versionString),
            "stage": .string(stage.rawValue),
            "chooseScreens": .bool((plan.choosesScreens || plan.awaitsScreens) && captures.isEmpty),
            "screens": .array(screens),
            "devices": .array(devices),
            "primaryLocale": .string(plan.primaryLocale),
            "locales": .array(locales),
            "capturesEachLanguage": .bool(plan.capturesEachLanguage),
            "simulatorSetup": mcpSimulatorSetup(bundleID: bundleID),
            "attemptsPerScreen": 3,
            "captured": .int(capturedCount),
            "total": .int(totalCaptures),
            "upload": [
                "url": .string(upload),
                "how": .string("curl -s --data-binary @capture.png -H 'Content-Type: image/png' \(upload)"),
                "then": "report_capture with the returned upload ID",
            ],
            "preflight": AutopilotPreflight.json(for: plan),
        ]
        json["choosingScreens"] = mcpChoosingScreens
        json["rehearsal"] = AutopilotPreflight.rehearsalJSON(for: plan)
        json["alsoMake"] = mcpAlsoMake(upload: upload)
        json["noScreenshots"] = mcpNoScreenshots
        return .object(json)
    }

    /// The devices `get_capture_plan` lists: the run's, or in a
    /// capture-only run the ones it redoes captures on (and the App
    /// Preview's, when it records moments again).
    private var mcpDisplays: [ScreenshotDisplayType] {
        guard isRecapturing, let recapture else { return plan.runDisplays }
        let redone = Set(recapture.targets.map(\.displayType))
        let recorded = recapture.momentIDs.isEmpty ? [] : Set(plan.previewDisplays)
        return plan.runDisplays.filter { redone.contains($0) || recorded.contains($0) }
    }

    /// The languages `get_capture_plan` lists: the run's, or in a
    /// capture-only run the ones it redoes (Alba's ja, not the other 13).
    private var mcpLocales: [String] {
        guard isRecapturing, let recapture, !recapture.targets.isEmpty else { return plan.capturedLocales }
        let redone = Set(recapture.locales)
        return plan.capturedLocales.filter(redone.contains)
    }

    /// `get_capture_plan`'s `simulatorSetup`: the commands to run (the
    /// fixes' last, also as `addedByFixes`), the fixes' notes, and how to
    /// get the alerts and sample data right.
    private func mcpSimulatorSetup(bundleID: String) -> JSONValue {
        let commands = simulatorCommands(bundleID: bundleID)
        // On this Mac the person's own appearance stays.
        let lightAppearance = plan.simulator.lightAppearance && !plan.capturesOnlyOnMac
        var simulator: [String: JSONValue] = [
            "lightAppearance": .bool(lightAppearance),
            "commands": .array(commands.map(JSONValue.string)),
        ]
        if !plan.simulator.extraCommands.isEmpty {
            simulator["addedByFixes"] = .array(plan.simulator.extraCommands.map(JSONValue.string))
        }
        if !plan.simulator.fixNotes.isEmpty {
            simulator["notes"] = .array(plan.simulator.fixNotes.map(JSONValue.string))
            simulator["notesAre"] = .string(AutopilotSimulatorSetup.notesNote)
        }
        if lightAppearance { simulator["alerts"] = .string(AutopilotSimulatorSetup.alertsNote) }
        // With nothing to run there's nothing to run on each simulator.
        if !commands.isEmpty, plan.displayTypes.count(where: { $0 != .mac }) > 1 {
            simulator["eachSimulator"] = .string(AutopilotSimulatorSetup.eachSimulatorNote)
        }
        if plan.simulator.usesSampleData {
            simulator["sampleData"] = .string(
                plan.simulator.sampleDataSteps.isEmpty
                    ? "Find the app's sample-data switch (a debug menu, launch argument or UI test helper) and use it."
                    : plan.simulator.sampleDataSteps
            )
            if plan.capturesEachLanguage, plan.simulator.sampleDataInEachLanguage {
                simulator["sampleDataLanguage"] = .string(AutopilotSimulatorSetup.sampleDataLanguageNote)
            }
        }
        return .object(simulator)
    }

    /// How to choose the screens and write their captions, while the
    /// assistant still chooses them.
    private var mcpChoosingScreens: JSONValue? {
        guard plan.makesScreenshots, plan.choosesScreens || plan.awaitsScreens, captures.isEmpty else { return nil }
        return .string(Self.choosingScreensHow)
    }

    /// How to choose the screens and write their captions, when the
    /// assistant chooses them: the set is a story, and each caption sells
    /// what the screen does for the person.
    static let choosingScreensHow = """
    Choose the screens as a story told in order: the first says what the app is for and shows its core moment \
    filled with life (App Store search results show only the first three, so they carry the promise, the main \
    feature and what sets the app apart), then one feature a screen, each different, ending with what keeps \
    people coming back (or the paid tier). Prefer screens full of believable content over settings, empty \
    states, sign-in or permission screens. Each caption is a short headline in the app's own voice: what the \
    person gets or feels, not the screen's name ("See who's around you", not "Nearby tab"), 2 to 6 words, at \
    most about 30 characters in the primary language, one idea, no ending period, nothing the App Store texts \
    and the project don't support (no prices, ratings, awards or "best"). The captions are translated later for \
    every language, so avoid puns and idioms that only work in the primary language.
    """

    /// Without screenshots, what the run makes and captures instead; nil
    /// when it makes them.
    private var mcpNoScreenshots: JSONValue? {
        guard !plan.makesScreenshots else { return nil }
        return .string("""
        This run makes no screenshots, only \(plan.extrasTitle ?? "its extras"): capture only the targets next_step \
        gives (the screens the header and search artwork show) and record the App Preview; the set stays as it is.
        """)
    }

    /// One of the set's screens in `get_capture_plan`: who added it, and
    /// `"steps": "auto"` when the assistant works out the steps.
    private func mcpScreen(_ screen: AutopilotScreen, slot: Int) -> JSONValue {
        var item: [String: JSONValue] = [
            "id": .string(screen.id), "slot": .int(slot), "name": .string(screen.name),
            "steps": .string(screen.steps), "caption": .string(screen.caption),
        ]
        // Added by the person, by hand or from a suggestion: kept when the
        // assistant replaces the screens.
        switch screen.origin {
        case .person: item["addedBy"] = "person"
        case .suggestion: item["addedBy"] = "suggestion"
        case nil: break
        }
        // Added with "Let Claude Code work out the steps".
        if screen.worksOutSteps == true, screen.steps.isEmpty {
            item["steps"] = "auto"
            item["how"] = .string("""
            The person added this screen by name: work out how to reach it from the app's code, add it to the UI tests \
            (\(plan.writtenFrom ?? "the screenshot tests")) as a test that captures it, then send the steps with \
            update_capture_plan and capture it like the others.
            """)
        }
        return .object(item)
    }

    /// "1320 × 2868"; iPhone Duo its inner display's, either way up (open,
    /// it's wider than tall), for its open screens and its cover display's
    /// for its closed ones; Apple Watch takes an Ultra's screen; Apple
    /// Vision Pro the app's window as it is; Mac this Mac's whole screen.
    static func capturePixelSize(_ display: ScreenshotDisplayType) -> String {
        switch display {
        case .iPad:
            String(localized: "\(display.portraitPixelSize.rotated.title) (landscape) or \(display.portraitPixelSize.title) (portrait)")
        case .iPhoneDuo:
            String(localized: """
            open: \(display.portraitPixelSize.rotated.title) or \(display.portraitPixelSize.title) (the inner display); \
            closed: \(CaptureSizeRules.duoOuterSize.title) (the cover display)
            """)
        case .watch: "422 × 514 (or 410 × 502)"
        case .visionPro: String(localized: "the app’s window, at least 600 px on its short side")
        case .mac: String(localized: "this Mac’s whole screen, menu bar included: about 16:10, e.g. 2880 × 1800 or a MacBook’s 3024 × 1964")
        default: display.portraitPixelSize.title
        }
    }

    /// iPad prefers landscape but takes portrait (see `howToCapture`).
    static func orientation(_ display: ScreenshotDisplayType) -> String {
        switch display {
        case .iPad: "landscape, or portrait when the UI tests can't rotate"
        case .visionPro, .mac: "landscape"
        default: "portrait"
        }
    }

    /// The status bar, appearance, permissions and fix commands to run
    /// before capturing. A plan captured only on this Mac has no simulator
    /// to set up, so only the fixes' stay.
    func simulatorCommands(bundleID: String) -> [String] {
        guard !plan.capturesOnlyOnMac else { return plan.simulator.extraCommands }
        var commands: [String] = []
        if plan.simulator.overridesStatusBar { commands.append(AutopilotSimulatorSetup.statusBarCommand) }
        if plan.simulator.lightAppearance { commands.append("xcrun simctl ui booted appearance light") }
        if plan.simulator.grantsPermissions, !bundleID.isEmpty {
            commands.append(AutopilotSimulatorSetup.permissionsCommand(bundleID: bundleID))
        }
        return commands + plan.simulator.extraCommands
    }
}
