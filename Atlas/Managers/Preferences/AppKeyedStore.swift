//
//  AppKeyedStore.swift
//  Atlas
//

/// A store every window shares, with a part for each app. Start Over takes
/// the sample app's part out, and its Undo puts it back.
@MainActor
protocol AppKeyedStore {
    /// Forgets what's kept for the app; what it returns puts it back.
    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void
}
