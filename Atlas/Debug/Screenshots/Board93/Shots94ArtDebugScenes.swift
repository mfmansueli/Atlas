//
//  Shots94ArtDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 3: Header and Search, the copy sheet (ids "sh94-art-…").
enum Shots94ArtDebugScenes {
    static let ids: [String] = []

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return nil
    }
}
#endif
