//
//  FakeAppleAdsService.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Apple Ads that isn't there: canned accounts and scores, and a log of
/// what it was asked. Nothing asks Apple.
actor FakeAppleAdsService: AppleAdsService {
    static let account = AppleAdsAccount(id: 11, name: "Northpier Studio")

    private var accountsAnswer: Result<[AppleAdsAccount], AppleAdsError> = .success([account])
    /// By account; `scores` answers for the others.
    private var problems: [Int64: AppleAdsError] = [:]
    private var scores: [String: Int] = [:]
    private var month: AppleAdsMonth? = AppleAdsMonth(year: 2026, month: 11)
    private(set) var asked: [(account: Int64, country: String, words: [String])] = []

    init(scores: [String: Int] = ["weather": 90]) {
        self.scores = scores
    }

    func set(accounts: Result<[AppleAdsAccount], AppleAdsError>) { accountsAnswer = accounts }
    func set(problem: AppleAdsError?, for account: Int64 = FakeAppleAdsService.account.id) { problems[account] = problem }
    func set(scores: [String: Int], month: AppleAdsMonth?) { (self.scores, self.month) = (scores, month) }

    func accounts(for _: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        try accountsAnswer.get()
    }

    func popularity(of words: [String], in country: String, for connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        asked.append((connection.account.id, country, words))
        if let problem = problems[connection.account.id] { throw problem }
        return AppleAdsPopularity(country: country, month: month, scores: scores.filter { words.contains($0.key) })
    }
}
