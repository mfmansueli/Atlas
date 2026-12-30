//
//  KeywordReasonCheckTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// README-DS §25: an assistant says what was counted, and never judges a
/// keyword.
@Suite("KeywordReasonCheck")
struct KeywordReasonCheckTests {
    @Test(arguments: [
        "It would rank higher.", "Better Ranking in search.", "A better position.", "Low difficulty.", "Easier to be found by.", "It's hard to win.",
        "Less competition.", "Fewer competitors use it.", "High search volume.",
    ])
    func aJudgementIsRefused(reason: String) {
        #expect(KeywordReasonCheck.refusal([reason])?.contains("Say what was counted") == true, "\(reason)")
    }

    @Test(arguments: [
        "Lumen has daily prompts, and none of your words says so.", "8 of 10 apps have 1,000 ratings or more, against 6 for “memories”.",
        "Hardware and easel aren't in the app.", "Only 1 of 10 apps has it in the name. People look for its popularity by country.",
        "It replaces “easy recipes”, which the app doesn't have.", "It replaces \"hard workout\".", "",
    ])
    func countsAndQuotedWordsAreFine(reason: String) {
        #expect(KeywordReasonCheck.refusal([reason, nil]) == nil, "\(reason)")
    }

    @Test func aPopularityNumberIsAtlassToGive() {
        #expect(KeywordReasonCheck.refusal(["Popularity 36, against 29."])?.contains("Atlas adds") == true)
        #expect(KeywordReasonCheck.refusal(["It fits.", "Its popularity is about 40"]) != nil, "Details too")
    }
}
