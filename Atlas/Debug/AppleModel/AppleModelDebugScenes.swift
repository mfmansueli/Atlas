//
//  AppleModelDebugScenes.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What Apple's model says in each DEBUG scene, never this Mac's own
/// answer: ready with nothing chosen, unless the scene is about another
/// state (README-DS §27).
enum AppleModelDebugScenes {
    @MainActor
    static func center(for id: String) -> AppleModelCenter {
        let model = DebugAppleTextModel(state: state(for: id))
        if id == "rv-apple-lang" { model.leavesOut = ["ja", "ko"] }
        if id == "sp-apple-lang" { model.leavesOut = ["ja", "de"] }
        let center = AppleModelCenter(model: model)
        center.isChosen = chosen.contains(id)
        center.alsoWritesReplies = beside.contains(id)
        center.alsoWritesSummaries = beside.contains(id)
        return center
    }

    static func state(for id: String) -> AppleModelState {
        switch id {
        case "co-noai", "set-assistants-apple-no": .unsupported
        case "co-aioff", "set-assistants-apple-off": .off
        case "co-load", "set-assistants-apple-load", "rv-apple-wait", "sp-apple-wait": .gettingReady
        default: .ready
        }
    }

    /// Scenes where Apple's model is the one who writes.
    private static let chosen: Set = [
        "set-assistants-apple-only", "set-assistants-apple-load", "rv-apple", "rv-apple-wait", "rv-apple-lang", "sp-apple", "sp-apple-wait",
        "sp-apple-lang", "sp-apple-done",
    ]
    /// Scenes where it writes replies and summaries beside an assistant.
    private static let beside: Set = ["set-assistants-apple"]
}
#endif
