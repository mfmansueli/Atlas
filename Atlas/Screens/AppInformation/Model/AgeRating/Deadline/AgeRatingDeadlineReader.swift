//
//  AgeRatingDeadlineReader.swift
//  Atlas
//

import Foundation

/// Which of an app's dated age rating answers are missing, for the places
/// outside App Information: from its page's model once it was read this
/// launch, else from the app's summary, a queued answer counting as given.
@MainActor
struct AgeRatingDeadlineReader {
    let summaries: AppSummaryStore
    let queue: ChangeQueue
    var now: () -> Date = { .now }
    var model: @MainActor (StoreApp.ID) -> AppInformationViewModel? = { _ in nil }

    func deadline(for appID: StoreApp.ID) -> AgeRatingDeadline? {
        if let model = model(appID), model.isLoaded { return model.ageRatingDeadline(now: now()) }
        guard let missing = summaries.appInformation[appID]?.value?.unansweredAgeRating else { return nil }
        let builder = AppInformationChangeBuilder(appID: appID, ids: AppInformationResourceIDs(appID: appID, appInfoID: ""), versionString: nil)
        let unanswered = missing.filter { queue.change(id: builder.changeID(.ageRating, $0.rawValue)) == nil }
        return AgeRatingDeadline(unanswered: unanswered, now: now())
    }
}
