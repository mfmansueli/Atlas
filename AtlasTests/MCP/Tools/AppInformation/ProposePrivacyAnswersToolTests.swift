//
//  ProposePrivacyAnswersToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_privacy_answers`: suggestions land in the worksheet unreviewed,
/// the person's answers stay theirs, open questions and the scan are
/// recorded, and bad answers are refused with what to fix.
@MainActor
@Suite("propose_privacy_answers")
struct ProposePrivacyAnswersToolTests {
    private let services = SampleAppInformationServices(privacy: PrivacyWorksheet())
    private let lumen = "0450000001"

    private var worksheet: PrivacyWorksheet { services.privacy.worksheet(for: lumen) }

    private func call(_ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
        let workspace = MCPTestFixtures.workspace(appInformation: services)
        var arguments = arguments
        arguments["appId"] = "Lumen Journal"
        return try await ProposePrivacyAnswersTool().call(MCPToolArguments(arguments), in: MCPToolContext(workspace: workspace, clientName: "Claude Code"))
    }

    private let purchases: JSONValue = [
        "type": "purchases",
        "collected": true,
        "purposes": ["APP_FUNCTIONALITY"],
        "linked": true,
        "tracking": false,
        "confidence": "high",
        "rationale": "RevenueCat keeps purchase history per app user ID.",
        "evidence": [
            ["kind": "sdk_manifest", "sdk": "RevenueCat", "version": "5.14.2", "entry": "NSPrivacyCollectedDataTypePurchaseHistory"],
            ["kind": "code", "path": "Lumen/Paywall/PaywallModel.swift", "line": 88, "excerpt": "try await Purchases.shared.purchase(package: package)"],
        ],
    ]

    @Test func answersWaitUnreviewedWithTheirEvidence() async throws {
        let outcome = try await call([
            "collects": true,
            "answers": [purchases],
            "open_questions": [[
                "id": "q1",
                "question": "Does your support backend keep the email address after it replies?",
                "affects": ["email"],
                "if_yes": ["summary": "Email Address becomes collected.", "collected": true, "purposes": ["APP_FUNCTIONALITY"], "linked": true],
                "if_no": ["summary": "Email Address stays not collected.", "collected": false],
            ]],
            "scan": ["repository": "northpier/lumen", "commit": "4f2c91a", "sdks": [["name": "RevenueCat", "version": "5.14.2"]]],
        ])
        #expect(outcome.result["queued"] == 1)
        #expect(outcome.result["results"] == [["type": "purchases", "status": "queued"]])
        #expect(outcome.result["collects"] == "queued")
        #expect(outcome.result["openQuestions"] == "queued")
        #expect(outcome.logLines == [.init(target: "Lumen Journal · App Privacy · Purchase History", outcome: .proposed)])

        let entry = try #require(worksheet[.purchases])
        #expect(entry.status == .unreviewed)
        #expect(entry.answer == PrivacyAnswer(collected: true, purposes: [.appFunctionality], linked: true))
        #expect(entry.suggestion?.evidence.count == 2)
        #expect(entry.suggestion?.evidence.last?.line == 88)
        #expect(worksheet.manifestDeclarations[.purchases] == ["RevenueCat 5.14.2"])
        #expect(worksheet.openQuestions.first?.ifYes?.answer?.linked == true)
        #expect(worksheet.runningScan == nil)
        #expect(worksheet.lastScan?.source == "northpier/lumen @ 4f2c91a")
        #expect(worksheet.lastScan?.suggestionCount == 1)
    }

    @Test func notFinalKeepsTheScanRunning() async throws {
        _ = try await call(["answers": [purchases], "final": false])
        #expect(worksheet.runningScan?.answeredTypes == [.purchases])
        #expect(worksheet.scans.isEmpty)
    }

    @Test func thePersonsAnswerStaysAndTheAssistantsIsAConflict() async throws {
        services.privacy.update(lumen) { $0.edit(.purchases, to: PrivacyAnswer(collected: true, purposes: [.analytics], linked: true)) }
        let outcome = try await call(["answers": [purchases]])
        #expect(outcome.result["conflicts"] == 1)
        #expect(outcome.result["results"]?.arrayValue?.first?["status"] == "conflict")
        #expect(worksheet[.purchases]?.answer.purposes == [.analytics])
        #expect(worksheet[.purchases]?.conflict?.answer.purposes == [.appFunctionality])
    }

    @Test(arguments: [
        (["type": "fingerprint", "collected": true, "purposes": ["ANALYTICS"]] as JSONValue,
         "Unknown data type “fingerprint”. Use an id from get_privacy_questionnaire."),
        (["type": "email", "collected": true, "purposes": ["SUPPORT"]] as JSONValue,
         "Purpose “SUPPORT” isn’t one of Apple’s six. Did you mean APP_FUNCTIONALITY?"),
        (["type": "email", "collected": true] as JSONValue,
         "Collected data needs at least one purpose. Use the ids from get_privacy_questionnaire."),
    ])
    func aBadAnswerIsRefusedWithWhatToFix(answer: JSONValue, reason: String) async throws {
        let outcome = try await call(["answers": [answer, purchases]])
        let results = try #require(outcome.result["results"]?.arrayValue)
        #expect(results.first?["status"] == "refused")
        #expect(results.first?["reason"] == .string(reason))
        #expect(results.last?["status"] == "queued")
        #expect(outcome.result["refused"] == 1)
        #expect(outcome.logLines.first?.outcome == .refused)
        #expect(worksheet.entries.keys.sorted { $0.rawValue < $1.rawValue } == [.purchases])
    }

    @Test func trackingAtHighConfidenceNeedsEvidenceOfTracking() async throws {
        let unsupported: JSONValue = ["type": "deviceId", "collected": true, "purposes": ["THIRD_PARTY_ADVERTISING"], "tracking": true, "confidence": "high"]
        let refused = try await call(["answers": [unsupported]])
        #expect(refused.result["results"]?.arrayValue?.first?["status"] == "refused")

        let medium: JSONValue = ["type": "deviceId", "collected": true, "purposes": ["THIRD_PARTY_ADVERTISING"], "tracking": true, "confidence": "medium"]
        let queued = try await call(["answers": [medium]])
        #expect(queued.result["results"]?.arrayValue?.first?["status"] == "queued")

        let evidenced: JSONValue = [
            "type": "advertising", "collected": true, "purposes": ["THIRD_PARTY_ADVERTISING"], "tracking": true, "confidence": "high",
            "evidence": [["kind": "code", "path": "Ads/Ads.swift", "line": 4, "excerpt": "ATTrackingManager.requestTrackingAuthorization"]],
        ]
        let accepted = try await call(["answers": [evidenced]])
        #expect(accepted.result["results"]?.arrayValue?.first?["status"] == "queued")
        #expect(worksheet[.advertising]?.answer.tracking == true)
    }

    @Test func aQuestionAboutAnUnknownTypeIsRefused() async throws {
        let outcome = try await call(["open_questions": [["id": "q9", "question": "Do you fingerprint?", "affects": ["fingerprint"]]]])
        let refusal: JSONValue = [
            "id": "q9", "status": "refused", "reason": "Unknown data type “fingerprint”. Use an id from get_privacy_questionnaire.",
        ]
        #expect(outcome.result["openQuestions"] == [refusal])
        #expect(worksheet.questions.isEmpty)
    }

    @Test func aQuestionWhoseAnswerSetsCollectedNeedsTheTypesItAffects() async throws {
        let outcome = try await call(["open_questions": [[
            "id": "q3",
            "question": "Do you keep purchase records on a server of your own?",
            "if_yes": ["summary": "Purchase History is collected.", "collected": true, "purposes": ["APP_FUNCTIONALITY"]],
        ]]])
        let refusal: JSONValue = [
            "id": "q3", "status": "refused",
            "reason": "An answer that sets collected needs the types it applies to in affects, ids from get_privacy_questionnaire.",
        ]
        #expect(outcome.result["openQuestions"] == [refusal])
        #expect(worksheet.questions.isEmpty)

        let summaryOnly = try await call(["open_questions": [["id": "q4", "question": "Anything else?", "if_yes": ["summary": "Tell me more."]]]])
        #expect(summaryOnly.result["openQuestions"] == "queued")
    }

    @Test func answeringAQuestionFillsInItsTypesAndTheFirstQuestion() async throws {
        _ = try await call([
            "collects": false,
            "answers": [["type": "purchases", "collected": false, "confidence": "high"]],
            "open_questions": [[
                "id": "q3",
                "question": "Do you tie purchases to users with the App Store Server API?",
                "affects": ["purchases"],
                "if_yes": ["summary": "Purchase History is collected, linked, for App Functionality.", "collected": true,
                           "purposes": ["APP_FUNCTIONALITY"], "linked": true],
                "if_no": ["summary": "Purchase History stays not collected."],
            ]],
        ])
        services.privacy.update(lumen) { $0.answerQuestion("q3", with: true) }
        #expect(worksheet.reviewedAnswers.collected[.purchases] == PrivacyAnswer(collected: true, purposes: [.appFunctionality], linked: true))
        #expect(worksheet.collects?.countedValue == true)
        #expect(worksheet.questionnaireJSON["answeredQuestions"]?.arrayValue?.first?["changed"] == ["purchases"])
    }

    /// `purchases` with another confidence, or none.
    private func purchases(confidence: JSONValue?) throws -> JSONValue {
        var object = try #require(purchases.objectValue)
        object["confidence"] = confidence
        return .object(object)
    }

    @Test(arguments: [
        ("high" as JSONValue, PrivacyConfidence.high),
        ("Medium" as JSONValue, .medium),
        ("low" as JSONValue, .low),
        (1 as JSONValue, .low),
        (2 as JSONValue, .medium),
        (3 as JSONValue, .high),
    ])
    func confidenceTakesOneToThreeAndTheOldWords(confidence: JSONValue, expected: PrivacyConfidence) async throws {
        let outcome = try await call(["answers": [purchases(confidence: confidence)]])
        #expect(outcome.result["queued"] == 1)
        #expect(worksheet[.purchases]?.suggestion?.confidence == expected)
    }

    @Test func confidenceLeftOutIsMedium() async throws {
        _ = try await call(["answers": [purchases(confidence: nil)]])
        #expect(worksheet[.purchases]?.suggestion?.confidence == .medium)
    }

    @Test(arguments: [4 as JSONValue, "maybe" as JSONValue])
    func anyOtherConfidenceIsRefusedWithWhatToSend(confidence: JSONValue) async throws {
        let outcome = try await call(["answers": [purchases(confidence: confidence)]])
        let result = try #require(outcome.result["results"]?.arrayValue?.first)
        #expect(result["status"] == "refused")
        let sent = confidence.intValue.map(String.init) ?? confidence.stringValue ?? ""
        #expect(result["reason"] == .string("confidence is \(sent); send 1 (not very sure), 2 (fairly sure) or 3 (sure). high, medium and low still work."))
        #expect(worksheet[.purchases] == nil)
    }

    @Test func detailsWaitBesideTheRationale() async throws {
        var object = try #require(purchases.objectValue)
        object["details"] = "RevenueCat 5.14.2 declares NSPrivacyCollectedDataTypePurchaseHistory; PaywallModel.swift:88 buys through it."
        _ = try await call(["answers": [.object(object)]])
        #expect(worksheet[.purchases]?.suggestion?.details?.hasPrefix("RevenueCat 5.14.2") == true)
    }

    @Test func aRationaleOverItsLimitIsRefusedBeforeTheCall() throws {
        var object = try #require(purchases.objectValue)
        object["rationale"] = .string(String(repeating: "r", count: 130))
        let refusal = AssistantTextCheck.refusal(
            ["appId": "Lumen Journal", "answers": [.object(object)]], schema: ProposePrivacyAnswersTool().definition.inputSchema
        )
        #expect(refusal == "answers[0].rationale is 130 characters; at most 110. Move the rest to details.")
    }

    @Test func aSuggestionSavedBeforeDetailsStillDecodes() throws {
        let suggestion = PrivacySuggestion(
            answer: .notCollected, confidence: .low, rationale: "No SDK collects it.", evidence: [], client: "Claude Code", details: "Gone."
        )
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(suggestion)) as? [String: Any])
        object["details"] = nil
        let old = try JSONSerialization.data(withJSONObject: object)
        let decoded = try JSONDecoder().decode(PrivacySuggestion.self, from: old)
        #expect(decoded.details == nil)
        #expect(decoded.rationale == "No SDK collects it.")
    }

    @Test func itIsGatedByTheAppInformationSwitch() {
        #expect(ProposePrivacyAnswersTool().definition.proposalKind == .appInformation)
    }
}
#endif
