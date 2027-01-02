//
//  AutopilotPreflight.swift
//  Atlas
//

import Foundation

/// What the assistant checks in the project before capturing: the things
/// that make captures fail in every language but the one the project was
/// written in, or every time the run is unattended. `get_capture_plan`
/// sends them with the rehearsal, and Atlas's own Claude Code is
/// told them too.
enum AutopilotPreflight {
    /// One sentence each, for `plan`'s devices: a Mac app runs on this Mac,
    /// with no simulator to have or to set up.
    static func checks(for plan: AutopilotPlan) -> [String] {
        guard !plan.runDisplays.contains(.iPhoneDuo), !plan.runDisplays.contains(.iPhone) else { return checks }
        let shared = checks.filter { $0 != permissions && $0 != simulators }
        guard plan.capturesOnlyOnMac else {
            return shared + [
                permissions,
                """
                Every planned device has a simulator on this Mac (xcrun simctl list devicetypes runtimes). Report a \
                missing one once with affectsDevice: true; don't download runtimes.
                """,
            ]
        }
        return shared + ["Nothing waits on a permission alert or the network: use local sample data."]
    }

    /// One sentence each, for an iPhone app.
    static let checks = [
        """
        UI tests find buttons, tabs and segments by accessibility identifier, never by their visible title: \
        app.buttons["Styles"] fails in every other language.
        """,
        "Sample data shown in the captures is in each language (names, entries, phrases), not only the primary one.",
        """
        UI tests take the language from the locale's testArguments (-testLanguage, -testRegion), never their own \
        -AppleLanguages or -AppleLocale.
        """,
        """
        Every command starts with xcodebuild or xcrun; switches go in a scheme or test plan, not VAR=value before it.
        """,
        permissions,
        """
        Keep what you read back (derived data, exported captures) in the project folder, e.g. build/, not /tmp: \
        Atlas's assistant reads only there. Find the built app with xcodebuild -showBuildSettings (BUILT_PRODUCTS_DIR).
        """,
        simulators,
    ]

    private static let permissions = """
    Nothing waits on a permission alert, the keyboard or the network: grant permissions with simctl and use local sample data.
    """

    private static let simulators = """
    Every planned device has a simulator on this Mac (xcrun simctl list devicetypes runtimes); iPhone Duo needs \
    iOS 27.1 or later. Report a missing one once with affectsDevice: true; don't download runtimes.
    """

    /// What to do when a check fails.
    static let whenACheckFails = """
    If you can change the project, fix it before capturing. If you can't, report it once with \
    report_capture_problem and changesProject: true, with the file and line to change as proposedFix: \
    Atlas holds that screen on that device in the other languages instead of failing it in each.
    """

    /// Why the rehearsal's language was chosen.
    static func rehearsalReason(locale: String, primaryLocale: String) -> String {
        let script = AutopilotPlan.script(of: locale)
        if script != AutopilotPlan.script(of: primaryLocale) {
            return "Its script differs from \(primaryLocale)'s, so text found by its \(primaryLocale) title and cut-off labels show up."
        }
        if locale == "de" || locale.hasPrefix("de-") {
            return "Its long words show labels that don't fit."
        }
        return "A language other than \(primaryLocale)."
    }

    /// `get_capture_plan`'s `rehearsal`; nil with one language.
    static func rehearsalJSON(for plan: AutopilotPlan) -> JSONValue? {
        guard let locale = plan.rehearsalLocale else { return nil }
        return [
            "locale": .string(locale),
            "why": .string(rehearsalReason(locale: locale, primaryLocale: plan.primaryLocale)),
            "how": """
            next_step gives every screen on every device in the primary language and this one first, then the \
            other languages. Whatever fails there fails once instead of in every language.
            """,
        ]
    }

    /// `get_capture_plan`'s `preflight`.
    static func json(for plan: AutopilotPlan) -> JSONValue {
        ["checks": .array(checks(for: plan).map(JSONValue.string)), "whenACheckFails": .string(whenACheckFails)]
    }
}
