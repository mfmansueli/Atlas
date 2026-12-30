//
//  AppInformationDebugScenes+AppTags.swift
//  Atlas
//

#if DEBUG
import SwiftUI

// App Tags on Lumen Journal (board 108), named after the board's:
//
// - `tg-list`: Apple's five tags, all shown.
// - `tg-sug`: Claude Code suggests hiding Meditation.
// - `tg-done`: that suggestion accepted: hidden, not pushed.
// - `tg-one`: only Journaling still shows, so it's locked.
// - `tg-none`: Apple hasn't made any.
// - `tg-push`: Meditation just hidden by hand, with the toast.
// - `tg-rp`: Review & Push with that change. `tg-rp-texts`: the English
//   description changes in the same push.
// - `tg-loading`, `tg-error`: the tags never finish loading; a 500.
// - `tg-key`: Apple refused the person's own key for the tags.
extension AppInformationDebugScenes {
    static let appTagsIDs = [
        "tg-list", "tg-sug", "tg-done", "tg-one", "tg-none", "tg-push", "tg-rp", "tg-rp-texts", "tg-loading", "tg-error", "tg-key",
    ]

    @MainActor
    static func appTagsScene(_ id: String) -> AnyView? {
        guard appTagsIDs.contains(id) else { return nil }
        var pending: [PendingChange?] = []
        switch id {
        case "tg-rp": pending = [SampleAppInformationContent.hidesMeditation]
        case "tg-rp-texts": pending = [SampleAppInformationContent.changesEnglishDescription, SampleAppInformationContent.hidesMeditation]
        case "tg-key":
            let path = AppTagListRequest.path(appID: DebugFixtures.AppID.lumen)
            OwnKeyRefusals.shared.note(isRefused: true, isAccepted: false, isRead: true, path: path, keyID: SetupDebugScenes.ownKeyID)
        default: break
        }
        var services = WorkspaceServices.debug
        services.appInformation = appTagsServices(id)
        return AnyView(DebugMainScene(
            services: services,
            section: .appInformation,
            pendingChanges: pending.compactMap(\.self),
            presentedSheet: id.hasPrefix("tg-rp") ? .review : nil,
            keyInUse: id == "tg-key" ? SetupDebugScenes.ownCredentials : nil
        ))
    }

    @MainActor
    private static func appTagsServices(_ id: String) -> SampleAppInformationServices {
        var services = SampleAppInformationServices()
        switch id {
        case "tg-one": services.lumenTags = SampleAppInformationContent.oneShownTag
        case "tg-none": services.lumenTags = []
        case "tg-loading", "tg-error":
            services.tagsDelay = id == "tg-loading" ? .seconds(24 * 60 * 60) : nil
            services.tagsError = .server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: "An unexpected error occurred.")
        case "tg-key": services.tagsError = .server(statusCode: 403, code: "FORBIDDEN_ERROR", detail: "This request is forbidden.")
        default: break
        }
        services.opening = SampleAppInformationServices.Opening { model in
            model.page = .appTags
            switch id {
            case "tg-loading": Task { await model.loadTags() }
            case "tg-sug": suggestHidingMeditation(on: model)
            case "tg-done":
                suggestHidingMeditation(on: model)
                if let suggestion = model.shownSuggestion(.appTag("Meditation")) { model.acceptSuggestion(suggestion) }
                model.suggestionToast = nil
            case "tg-push":
                if let tag = model.tagsTable?.row(named: "Meditation") { model.setTag(tag, shown: false) }
            default: break
            }
        }
        return services
    }

    @MainActor
    private static func suggestHidingMeditation(on model: AppInformationViewModel) {
        suggest(
            AppInformationSuggestionSlot.hidden, for: AppInformationSuggestionSlot.appTag("Meditation").target, on: model,
            reason: "Lumen has no meditations, so people who tap this tag won’t find what they expect."
        )
    }
}
#endif
