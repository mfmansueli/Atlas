//
//  FreeAppChoiceDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 102's Free app step (`-AtlasDebugScene <id>`):
///
/// - `free-app` (canvas `h-app`): Free, no app picked yet, the sample
///   account's apps: “Which app is yours to manage on Free?”, the most
///   active one marked and picked; Manage opens it in the library.
enum FreeAppChoiceDebugScenes {
    static let ids = ["free-app"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return AnyView(DebugMainScene(selectedAppID: nil, suggestions: SuggestionsSampleData.store(), isFree: true))
    }
}
#endif
