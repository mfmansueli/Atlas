//
//  LoopDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Boards 99 and 100's sample data, for Lumen Journal: the five-step grow
/// plan (illustrative numbers, as the boards say) and its change to the
/// app's code on `atlas/free-week`.
enum LoopDebugData {
    static let appID = DebugFixtures.AppID.lumen
    static let appName = "Lumen Journal"
    static let createdAt = Date(timeIntervalSince1970: 1_795_867_200) // 28 Nov 2026
    static let checkOn = Date(timeIntervalSince1970: 1_797_768_000) // 20 Dec 2026

    // MARK: - Grow plan (board 99)

    static func plan(_ variant: Variant = .arrived) -> GrowPlan {
        var steps = [
            step(1, "Unblock 1.4", why: "Nothing you change reaches people until 1.4 is approved.", expected: "6 waiting changes go live",
                 impact: .blocksReview, area: .release),
            step(2, "Show the free week in onboarding", why: "0 of 24 downloads started a trial; onboarding never shows Premium.",
                 expected: "about 1 in 10 start a trial", kind: (.revenue, .app),
                 Extra(sure: .fairlySure, change: "After the 3rd onboarding screen, a Premium page with “Try free for 7 days”.")),
            step(3, "Italian promotional text", why: "Both ratings (5 ★) come from Italy, where the page is in English.",
                 expected: "more Italian page views download", kind: (.reach, .storePage),
                 Extra(sure: .notVerySure, gloss: "“Begin each day with one small step.”")),
            step(4, "Restore the Nov 4 screenshots", why: "Search taps halved since the new ones went live (14% → 7%).",
                 expected: "search taps back near 14%", kind: (.reach, .screenshots), Extra(sure: .notVerySure)),
            step(5, "Portuguese (Brazil) subtitle and keywords", why: "Lumen has no Portuguese page; 2 suggested fields wait in Store Page.",
                 expected: "first search impressions in Brazil", kind: (.polish, .storePage), Extra(sure: .notVerySure)),
        ]
        switch variant {
        case .arrived:
            break
        case .partial:
            steps[0].decision = .done
            steps[1].decision = .accepted
            steps[2].decision = .accepted
            steps[3].decision = .dismissed
        case .italyLeftOut:
            steps[2] = step(
                3, "German subtitle and keywords", why: "Germany is Lumen’s 2nd search market with Italy left out: 96 impressions.",
                expected: "more German search impressions", kind: (.reach, .storePage),
                Extra(sure: .notVerySure, note: "Replaces the Italian step: Italy is left out of Analytics")
            )
        }
        return GrowPlan(id: "plan-debug", appID: appID, client: "Claude Code", createdAt: createdAt, checkOn: checkOn, steps: steps)
    }

    enum Variant {
        case arrived
        case partial
        case italyLeftOut
    }

    /// What a step says beside its words: how sure, its change, gloss
    /// and note.
    private struct Extra {
        var sure: HowSure?
        var change: String?
        var gloss: String?
        var note: String?
    }

    private static func step(
        _ order: Int, _ title: String, why: String, expected: String, impact: GrowPlanImpact, area: GrowPlanArea
    ) -> GrowPlanStep {
        step(order, title, why: why, expected: expected, kind: (impact, area), Extra())
    }

    private static func step(
        _ order: Int, _ title: String, why: String, expected: String, kind: (GrowPlanImpact, GrowPlanArea), _ extra: Extra
    ) -> GrowPlanStep {
        GrowPlanStep(
            id: "step-\(order)", order: order, title: title, why: why, expected: expected, impact: kind.0, area: kind.1,
            change: extra.change, note: extra.note,
            layers: SuggestionLayers(details: nil, confidence: extra.sure, gloss: extra.gloss).nonEmpty
        )
    }

    // MARK: - Change the App… (board 100)

    static let folder = ProjectFolderPath.expanded("~/Developer/Lumen")

    static var request: ChangeAppRequest {
        let step = plan().steps[1]
        var request = ChangeAppRequest.step(step, app: DebugFixtures.lumen)
        request.title = "Show the free week in onboarding"
        return request
    }

    static func link(_ phase: ChangeAppPhase) -> ChangeAppLink {
        var link = ChangeAppLink(
            id: "change-debug", request: request, branch: "atlas/free-week", baseBranch: "main", projectFolder: folder, startedAt: createdAt
        )
        link.phase = phase
        link.finishedAt = phase == .running ? nil : createdAt.addingTimeInterval(240)
        switch phase {
        case .changed, .waitingForBuild, .buildReady: link.report = changed
        case .failed: link.report = failed
        case .running, .stopped: break
        }
        if phase == .buildReady {
            link.build = ChangeAppLink.Build(number: "45", uploaded: createdAt.addingTimeInterval(3600), version: "1.4")
        }
        return link
    }

    static var changed: ChangeAppReport {
        ChangeAppReport(
            status: .changed, summary: "Onboarding now ends on a Premium page with the free week.",
            files: [
                ChangeAppReport.File(path: "Onboarding/OnboardingView.swift", added: 52, removed: 4),
                ChangeAppReport.File(path: "Onboarding/PremiumOfferPage.swift", added: 30, removed: 0, isNew: true),
                ChangeAppReport.File(path: "Localizable.xcstrings", added: 46, removed: 0, languages: 23),
            ],
            built: true, testsPassed: 14, testsFailed: 0, commit: "3f9c2e1", commits: 1, reportedAt: createdAt.addingTimeInterval(240)
        )
    }

    static var failed: ChangeAppReport {
        ChangeAppReport(
            status: .failed, summary: nil,
            files: [ChangeAppReport.File(path: "Onboarding/OnboardingView.swift", added: 52, removed: 4)],
            built: false, commit: "3f9c2e1", commits: 2,
            problem: ChangeAppReport.Problem(file: "OnboardingView.swift", line: 88, message: "“PremiumOfferPage” isn’t in the Lumen target."),
            reportedAt: createdAt.addingTimeInterval(240)
        )
    }

    /// The project Atlas found for Link Lumen's Xcode Project.
    static var foundProject: ChangeAppProject {
        ChangeAppProject(
            folder: folder, projectName: "Lumen.xcodeproj", projectPath: folder + "/Lumen.xcodeproj", matchesBundleID: true
        )
    }
}
#endif
