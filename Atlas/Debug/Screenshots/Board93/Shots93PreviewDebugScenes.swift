//
//  Shots93PreviewDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 4: the Preview sheet (ids "sh93-pv-…").
enum Shots93PreviewDebugScenes {
    static let ids: [String] = []

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return nil
    }
}
#endif
