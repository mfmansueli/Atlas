//
//  AgeRatingAnswerRefusal.swift
//  Atlas
//

import Foundation

/// Apple refused an age rating answer because the questionnaire can't
/// change now, which may be so while the app only has a version on the App
/// Store (its documentation doesn't say). Atlas says what gets the answer
/// in: the next version's questionnaire takes it
/// (`AppInformationViewModel.retargetAgeRatingChanges`).
struct AgeRatingAnswerRefusal: LocalizedError, Equatable {
    /// Apple's code and words, for Details.
    var details: String

    /// Nil for any other refusal, and for a value Apple doesn't take.
    init?(_ error: any Error) {
        guard let error = error as? AppStoreConnectError, error.isStateRefusal else { return nil }
        details = error.pushFailureText
    }

    /// The same for one request of a push; nil when it isn't an age rating
    /// answer.
    init?(_ error: any Error, requests: [PushRequest]) {
        guard requests.contains(where: { $0.path.hasPrefix("/v1/ageRatingDeclarations/") }) else { return nil }
        self.init(error)
    }

    var copy: AppleErrorCopy {
        AppleErrorCopy(
            summary: String(
                localized: "Apple doesn’t take age rating answers for this version now. Start the next one, then send them again.",
                comment: "kind:error · an age rating answer Apple refused"
            ),
            details: details
        )
    }

    var errorDescription: String? { copy.text }
}
