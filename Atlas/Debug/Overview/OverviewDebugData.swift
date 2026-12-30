//
//  OverviewDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 105's sample Overview, for Lumen Journal 1.4: two weeks after new
/// screenshots halved who opens the page from search, 28 downloads and no
/// free trial.
enum OverviewDebugData {
    static let appID = DebugFixtures.AppID.lumen
    static let appName = "Lumen Journal"
    static let version = SampleReleaseData.versionString
    static let liveVersion = "1.3"
    /// The release scenes' day: Nov 16, 2026.
    static let now = SampleReleaseData.today

    static func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: now) ?? now
    }

    // MARK: - App Review risks

    /// What’s New: English (U.S.) names this version, and the other 9
    /// languages the last one until they're fixed.
    static func whatsNew(isFixed: Bool) -> [StoreLocale: String] {
        var texts = SampleReleaseData.whatsNew
        texts[SampleReleaseData.missingLocale] = SampleReleaseData.suggestedWhatsNew
        return texts.reduce(into: [:]) { all, entry in
            all[entry.key] = "\(appName) \(isFixed || entry.key == .englishUS ? version : liveVersion): \(entry.value)"
        }
    }

    private static let oldNotes = whatsNew(isFixed: false).filter { $0.key != .englishUS }.sorted { $0.key.name < $1.key.name }

    static var whatsNewRisk: ReviewRisk {
        ReviewRisk(
            check: .whatsNew, subject: "otherVersion", level: .likely, title: "What’s New describes \(liveVersion)",
            why: "You’re preparing \(version), and \(oldNotes.count) languages still say \(liveVersion).",
            evidence: oldNotes.map { ReviewRiskEvidence(place: "What’s New · \($0.key.name)", excerpt: $0.value, locale: $0.key.code) },
            fix: ReviewRiskFix(advice: "Write What’s New for this version.", tool: "suggest_fields")
        )
    }

    static var linkRisk: ReviewRisk {
        ReviewRisk(
            check: .links, subject: "broken.https://lumen.example/privacy", level: .likely, title: "The Privacy Policy URL doesn’t open",
            why: "https://lumen.example/privacy answered 404 when Atlas checked.",
            evidence: [ReviewRiskEvidence(place: "Privacy Policy URL · English (U.S.)", excerpt: "https://lumen.example/privacy", locale: "en-US")],
            howSure: .sure,
            fix: ReviewRiskFix(
                advice: "Put in a link that works, or fix the page on your site.", tool: "suggest_fields",
                arguments: ["field": ListingField.privacyPolicyURL.rawValue]
            )
        )
    }

    static func report(_ risks: [ReviewRisk]) -> ReviewRiskReport {
        ReviewRiskReport(appID: appID, appName: appName, checkedAt: .now, versionString: version, risks: risks, notChecked: [])
    }

    // MARK: - What there's time for

    static var priceCut: PendingChange {
        var change = PendingChange(
            id: PriceChangeFactory.changeID(productID: "lumen.plus.monthly", territoryID: "USA"), appID: appID, section: .subscriptionPricing,
            group: "Lumen Plus Monthly",
            title: "United States", flagRegion: "US", oldValue: "$4.99", newValue: "$1.99", requests: []
        )
        change.deltaPercent = -60
        change.createdAt = day(-6)
        return change
    }

    @MainActor
    static func suggestions() -> FieldSuggestionStore {
        let store = FieldSuggestionStore()
        if let korean = StoreLocaleCatalog.locale(code: "ko") {
            for (field, value) in [(ListingField.subtitle, "하루를 돌아보는 시간"), (.keywords, "일기,감정,감사,기록,회고")] {
                store.add(
                    appID: appID, target: .storePage(korean, field), value: value,
                    reason: "Lumen has no Korean page, and people there search in Korean.", source: .assistant(client: "Claude Code")
                )
            }
        }
        for code in ["it", "de-DE", "fr-FR"] {
            guard let locale = StoreLocaleCatalog.locale(code: code) else { continue }
            store.add(
                appID: appID, target: .storePage(locale, .promotionalText), value: "Begin each day with one small step.",
                reason: "The Mood Calendar is new, and the page doesn’t say it.", source: .assistant(client: "Claude Code")
            )
        }
        return store
    }

    static var trialFinding: AnalyticsFinding {
        AnalyticsFinding(
            id: "assistant.free-week", source: .assistant("Claude Code"), title: "Tell new people about the free week",
            why: "28 people downloaded Lumen Journal and none started a free trial. The first screens never mention it.",
            numbers: [FindingNumber(label: "Started a free trial", value: "0 of 28")], sureness: .fairlySure,
            surenessDetail: "28 downloads in 28 days", action: .appCode, date: day(-1)
        )
    }

    // MARK: - Results

    /// New screenshots in English (U.S.), live 11 days ago.
    static var screenshotsPush: PushRecord {
        PushRecord(
            id: screenshotsPushID, date: day(-11), appID: appID, appName: appName, title: "Screenshots", pushed: [],
            screenshots: ScreenshotPushSummary(pushedCount: 8, failures: [], locales: ["en-US"], keptLocales: ["en-US"], backupID: nil, isRestore: false)
        )
    }

    private static let screenshotsPushID = UUID(uuidString: "105C0DE0-0000-4000-8000-000000000105") ?? UUID()

    // MARK: - Numbers

    /// 56 days: 14% opened the page from search before the screenshots, 7%
    /// since; 28 downloads in the last 28 days, half of them from search.
    static var archive: EngagementArchive {
        let today = AnalyticsDay(now)
        var facts: [EngagementFact] = []
        for offset in 1...56 {
            var search = EngagementFact(day: today.adding(-offset), territory: "US", source: "App Store Search", device: "iPhone")
            search.impressions = 42
            search.pageViews = offset <= 11 ? 3 : 6
            search.downloads = offset % 2
            var other = EngagementFact(day: today.adding(-offset), territory: "US", source: "App Referrer", device: "iPhone")
            other.pageViews = 1
            other.downloads = (offset + 1) % 2
            facts += [search, other]
        }
        return EngagementArchive(facts: facts)
    }

    /// The app's first days: 3 downloads.
    static var firstDaysArchive: EngagementArchive {
        let today = AnalyticsDay(now)
        let facts = (1...3).map { offset in
            var fact = EngagementFact(day: today.adding(-offset), territory: "US", source: "App Store Search", device: "iPhone")
            fact.impressions = 6
            fact.pageViews = 1
            fact.downloads = 1
            return fact
        }
        return EngagementArchive(facts: facts)
    }

    @MainActor
    static func analytics(_ archive: EngagementArchive, findsTrials: Bool = true) -> AnalyticsStore {
        let store = AnalyticsStore()
        store.now = { now }
        var findings = AnalyticsFindingsState()
        if findsTrials { findings.fromAssistants = [trialFinding] }
        store.load(
            appID: appID, record: AnalyticsAppRecord(askedOn: day(-90), lastChecked: now, announcedArrival: true), archive: archive, findings: findings
        )
        var sales = SalesArchive()
        sales.days = Set((1...56).map { AnalyticsDay(now).adding(-$0).number })
        store.load(sales: sales, vendorNumber: "85012345")
        return store
    }

    // MARK: - The grow plan

    static func plan(isUnderWay: Bool = false) -> GrowPlan {
        var steps = [
            step(
                1, "Tell new people about the free week", why: "0 of 28 people started a free trial", kind: (.revenue, .app),
                expected: "about 1 in 10 start a trial"
            ),
            step(2, "Send your US price cut", why: "$4.99 → $1.99, changed 6 days ago", kind: (.revenue, .pricing), expected: "more people pay in the US"),
            step(
                3, "Go back to the old screenshots", why: "Half as many people open the page now", kind: (.reach, .screenshots),
                expected: "14% open the page again"
            ),
            step(4, "Add Korean", why: "Subtitle and keywords are written", kind: (.reach, .storePage), expected: "first downloads from Korea"),
            step(
                5, "Add promotional text in Italian", why: "Your only 2 ratings come from Italy", kind: (.polish, .storePage),
                expected: "more people in Italy download"
            ),
        ]
        if isUnderWay {
            steps[0].decision = .accepted
            steps[1].decision = .done
            steps[2].decision = .dismissed
        }
        return GrowPlan(id: "plan-ov", appID: appID, client: "Claude Code", createdAt: day(-1), checkOn: day(22), steps: steps)
    }

    private static func step(
        _ order: Int, _ title: String, why: String, kind: (GrowPlanImpact, GrowPlanArea), expected: String
    ) -> GrowPlanStep {
        GrowPlanStep(
            id: "step-\(order)", order: order, title: title, why: why, expected: expected, impact: kind.0, area: kind.1,
            layers: SuggestionLayers(details: nil, confidence: .fairlySure, gloss: nil).nonEmpty
        )
    }

    /// The plan's first step, changed in Xcode and waiting for a build.
    static var planLink: ChangeAppLink {
        var link = LoopDebugData.link(.waitingForBuild)
        link.request = ChangeAppRequest.step(plan().steps[0], app: DebugFixtures.lumen)
        return link
    }

    // MARK: - After a rejection

    static var rejection: RejectionReport {
        RejectionReport(
            appID: appID, versionString: version, client: "Claude Code", receivedAt: now, summary: "the demo account didn’t sign in.",
            fixes: [
                RejectionFix(id: "1", title: "Update the demo account", line: "You type the password", place: .reviewInformation),
                RejectionFix(id: "2", title: "Say where the subscription is", line: "Claude Code wrote the note", place: .reviewInformation),
                RejectionFix(id: "3", title: "Reply to App Review", line: "The answer is written; you send it", place: .reply),
            ]
        )
    }
}
#endif
