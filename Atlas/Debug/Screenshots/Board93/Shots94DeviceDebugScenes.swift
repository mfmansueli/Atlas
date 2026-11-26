//
//  Shots94DeviceDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Screenshots, boards 93A and 94, as DEBUG scenes (`-AtlasDebugScene <id>`).
/// Agent 2: the device menu, Sizes, the grid and empty devices (ids "sh94-dev-…").
enum Shots94DeviceDebugScenes {
    static let ids: [String] = []

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        return nil
    }
}
#endif
