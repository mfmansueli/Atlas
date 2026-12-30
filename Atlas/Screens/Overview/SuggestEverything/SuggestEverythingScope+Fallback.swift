//
//  SuggestEverythingScope+Fallback.swift
//  Atlas
//

@MainActor
extension SuggestEverythingScope {
    /// Before the pages are read: everything, for the next version once it's
    /// started, else for the one on the App Store.
    static func fallback(app: StoreApp, versions: StoreVersionStore?, summaries: AppSummaryStore) -> SuggestEverythingScope {
        let version: String? = if let context = versions?.context(for: app.id) {
            context.isNextStarted ? context.nextNumber : context.liveNumber
        } else {
            summaries.storePage[app.id]?.value?.versionString
        }
        return SuggestEverythingScope(appName: app.name, versionString: version)
    }
}
