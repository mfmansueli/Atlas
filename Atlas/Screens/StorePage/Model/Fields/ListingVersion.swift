//
//  ListingVersion.swift
//  Atlas
//

import Foundation

/// The app version whose store page is being edited: its number, and where
/// App Store Connect has it.
struct ListingVersion: Identifiable, Hashable, Sendable {
    /// The version string, e.g. `1.4`.
    let versionString: String
    let state: ListingVersionState
    /// The app's first version has no What's New.
    let isFirstVersion: Bool

    init(_ versionString: String, state: ListingVersionState, isFirstVersion: Bool = false) {
        self.versionString = versionString
        self.state = state
        self.isFirstVersion = isFirstVersion
    }

    var id: String { versionString }

    /// Version-level fields can be changed. App-level fields can be
    /// changed even when no version is editable.
    var isEditable: Bool { state.isEditable }
}
