//
//  Shots93TopDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 1: the top, the language strip and the controls row (ids "sh93-…").
enum Shots93TopDebugScenes {
    static let ids: [String] = []

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return nil
    }
}
#endif
