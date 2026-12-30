//
//  DesignSystemDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The DEBUG scenes of the design system:
///
/// - `ds-catalog`: the Design System Catalog (Debug → Design System
///   Catalog…, ⌥⌘D) as the main window.
/// - `ds-words`: its Check Words section alone.
enum DesignSystemDebugScenes {
    static let ids = ["ds-catalog", "ds-words"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "ds-catalog": AnyView(DesignSystemCatalogView())
        case "ds-words": AnyView(ScrollView { CatalogWordsSection().padding(Spacing.large) })
        default: nil
        }
    }
}
#endif
