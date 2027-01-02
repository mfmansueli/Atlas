//
//  AppleAdsStore+Ideas.swift
//  Atlas
//

import Foundation

// Ideas from Apple: each list is asked for once per connection, and nil
// until it came.
extension AppleAdsStore {
    /// The words Apple suggests for the app in `country`.
    func ideas(for appID: String, in country: String) -> [AppleAdsIdea]? {
        ideaAnswers.words[.init(subject: appID, country: country.uppercased())]
    }

    /// The phrases Apple suggests for the app, whatever the country.
    func phrases(for appID: String) -> [AppleAdsIdea]? {
        ideaAnswers.phrases[appID]
    }

    /// What people search most in a category.
    func mostSearched(in genre: AppleAdsGenre, country: String) -> AppleAdsMostSearched? {
        ideaAnswers.mostSearched[.init(subject: genre.rawValue, country: country.uppercased())]
    }

    func readIdeas(for appID: String, in country: String) async throws(AppleAdsError) {
        guard ideas(for: appID, in: country) == nil else { return }
        let country = country.uppercased()
        try await ask { service, connection throws(AppleAdsError) in
            try await service.ideas(for: appID, in: country, with: connection)
        } keep: { answers, ideas in
            answers.words[.init(subject: appID, country: country)] = ideas
        }
    }

    func readPhrases(for appID: String) async throws(AppleAdsError) {
        guard phrases(for: appID) == nil else { return }
        try await ask { service, connection throws(AppleAdsError) in
            try await service.phrases(for: appID, with: connection)
        } keep: { answers, phrases in
            answers.phrases[appID] = phrases
        }
    }

    func readMostSearched(in genre: AppleAdsGenre, country: String) async throws(AppleAdsError) {
        guard mostSearched(in: genre, country: country) == nil else { return }
        let country = country.uppercased()
        try await ask { service, connection throws(AppleAdsError) in
            try await service.mostSearched(in: genre, country: country, with: connection)
        } keep: { answers, list in
            answers.mostSearched[.init(subject: genre.rawValue, country: country)] = list
        }
    }
}
