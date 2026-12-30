//
//  SampleAppDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 114's Sample App (`-AtlasDebugScene <id>`): the real window over
/// the sample's own services, in memory.
///
/// - `sm-welcome`, `sm-connect`: before a key, and Connect opened from the
///   sample.
/// - `sm-ov`: the Overview; `sm-ov-acct` next to an account; `sm-wait`,
///   `sm-rejected`, `sm-approved` after Submit; `sm-submit` with the sheet.
/// - `sm-rp`, `sm-pushing`, `sm-after`, `sm-pushed`, `sm-act`: Review &
///   Push, before, during and after, and its activity.
/// - `sm-stg`, `sm-stg-pro`, `sm-stg-ai`: Settings over the sample; `sm-pw`: its
///   paywall.
/// - `sm-pp-wait`, `sm-pp-approved`, `sm-pp-rejected`: a custom product page
///   after Submit.
/// - `sm-need`, `sm-need-code`: what Make Screenshots… and Change the App…
///   open.
/// - `sm-over`: after Start Over. `sm-page-<section>`: any page.
enum SampleAppDebugScenes {
    static let ids = [
        "sm-welcome", "sm-connect", "sm-ov", "sm-ov-acct", "sm-wait", "sm-rejected", "sm-approved", "sm-submit",
        "sm-rp", "sm-pushing", "sm-after", "sm-pushed", "sm-act", "sm-over",
        "sm-stg", "sm-stg-pro", "sm-stg-ai", "sm-pw", "sm-pp-wait", "sm-pp-approved", "sm-pp-rejected",
        "sm-need", "sm-need-code",
    ] + AppWorkspaceSection.allCases.map { "sm-page-\($0.rawValue)" }

    /// The scenes where a key is already saved.
    static func hasAccount(_ id: String) -> Bool { id == "sm-ov-acct" }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return AnyView(SampleAppDebugScene(id: id))
    }
}
#endif
