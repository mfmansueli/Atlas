//
//  FakeAppleAdsService.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Apple Ads that isn't there: canned accounts, scores and ideas, and a log
/// of what it was asked. Nothing asks Apple.
actor FakeAppleAdsService: AppleAdsService {
    static let account = AppleAdsAccount(id: 11, name: "Northpier Studio")

    private var accountsAnswer: Result<[AppleAdsAccount], AppleAdsError> = .success([account])
    /// By account; `scores` answers for the others.
    private var problems: [Int64: AppleAdsError] = [:]
    private var scores: [String: Int] = [:]
    private var month: AppleAdsMonth? = AppleAdsMonth(year: 2026, month: 11)
    private(set) var asked: [(account: Int64, country: String, words: [String])] = []

    /// Ideas by country; the phrases have none.
    private var ideas: [String: [AppleAdsIdea]] = [:]
    private var phrases: [AppleAdsIdea] = []
    private var lists: [AppleAdsGenre: [AppleAdsIdea]] = [:]
    /// Why one list doesn't come, while the others do.
    private var listProblems: [IdeasPart: AppleAdsError] = [:]
    private(set) var askedLists: [IdeasPart] = []
    private(set) var askedAppIDs: Set<String> = []

    init(scores: [String: Int] = ["weather": 90]) {
        self.scores = scores
    }

    func set(accounts: Result<[AppleAdsAccount], AppleAdsError>) { accountsAnswer = accounts }
    func set(problem: AppleAdsError?, for account: Int64 = FakeAppleAdsService.account.id) { problems[account] = problem }
    func set(scores: [String: Int], month: AppleAdsMonth?) { (self.scores, self.month) = (scores, month) }

    /// In Apple's order, without its own numbers.
    func set(ideas texts: [String], in country: String = "US") { ideas[country] = texts.map { AppleAdsIdea(text: $0, popularity: nil) } }
    func set(phrases texts: [String]) { phrases = texts.map { AppleAdsIdea(text: $0, popularity: nil) } }
    func set(list: [AppleAdsIdea], for genre: AppleAdsGenre) { lists[genre] = list }
    func set(listProblem: AppleAdsError?, for part: IdeasPart) { listProblems[part] = listProblem }

    func accounts(for _: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        try accountsAnswer.get()
    }

    func popularity(of words: [String], in country: String, for connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        asked.append((connection.account.id, country, words))
        if let problem = problems[connection.account.id] { throw problem }
        return AppleAdsPopularity(country: country, month: month, scores: scores.filter { words.contains($0.key) })
    }

    func ideas(for appID: String, in country: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        try log(.words, appID: appID)
        return ideas[country] ?? []
    }

    func phrases(for appID: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        try log(.phrases, appID: appID)
        return phrases
    }

    func mostSearched(in genre: AppleAdsGenre, country _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsMostSearched {
        try log(.category)
        return AppleAdsMostSearched(week: .latest(at: Date(timeIntervalSince1970: 1_798_800_000)), words: lists[genre] ?? [])
    }

    private func log(_ part: IdeasPart, appID: String? = nil) throws(AppleAdsError) {
        askedLists.append(part)
        if let appID { askedAppIDs.insert(appID) }
        if let problem = listProblems[part] { throw problem }
    }
}
