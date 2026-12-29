//
//  NextUpDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The menu bar's sample list (board 103): Alba 1.2.2 waits for 4 answers,
/// then what can help it grow, in board 105's words.
enum NextUpDebugData {
    static let appName = "Alba"
    /// Nov 29, 2026, 14:32: the board's day.
    static let now = Date(timeIntervalSince1970: 1_795_962_720)

    static func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: now) ?? now
    }

    static var entries: [NextUpEntry] {
        [
            inMenu("4 answers · Answer…", entry(
                "blocker.1.2.2", (.blocksAppReview, .distantFuture), (.warn, "questionmark.circle"), "Answer 4 questions to submit 1.2.2",
                "Apple needs them before you submit", .open(.appInformation, .openAppInformationPage(.ageRating))
            )),
            entry(
                "risk.whatsNew:de-DE:otherVersion", (.blocksAppReview, day(-1)), (.neutral, "doc.text"), "What’s New has the wrong version",
                "14 languages still say 1.2.1", .open(.storePage, .showLanguage("de-DE"))
            ),
            entry(
                "waiting.prices", (.revenue, day(-6)), (.neutral, "tag"), "Send your US price cut", "$4.99 → $1.99 · you made it 6 days ago", .reviewPush
            ),
            entry(
                "suggestions.locale.pt-BR", (.reach, day(-4)), (.ai, "sparkles"), "Add Portuguese (Brazil)", "Subtitle and keywords are written",
                .open(.storePage, .showLanguage("pt-BR"))
            ),
            entry(
                "risk.links:supportURL.missing", (.polish, day(-5)), (.neutral, "globe"), "Add the support link in 22 languages",
                "English (U.S.) already has it", .copyPrimaryField(.supportURL, locales: [])
            ),
            entry(
                "reviews.replies", (.reach, day(-7)), (.ai, "star.bubble"), "Answer 2 reviews", "Replies are written in each language",
                .open(.reviews, nil)
            ),
            entry(
                "risk.links:privacy", (.blocksAppReview, day(-2)), (.neutral, "link"), "The Privacy Policy link doesn’t open",
                "Apple opens it during review", .open(.appInformation, .openAppInformationPage(.general))
            ),
            entry(
                "finding.keywords", (.polish, day(-3)), (.neutral, "chart.line.uptrend.xyaxis"), "Use the keywords your name wastes",
                "5 languages repeat it in keywords", .open(.storePage, nil)
            ),
        ]
    }

    private static func entry(
        _ id: String, _ order: (NextUpImpact, Date), _ lead: (NextUpLeadTone, String), _ title: String, _ line: String,
        _ effect: NextUpEffect
    ) -> NextUpEntry {
        NextUpEntry(
            impact: order.0, date: order.1,
            row: OverviewRowContent(id: id, tone: lead.0, lead: .symbol(lead.1), title: title, line: line, action: .effect(effect)),
            menuDetail: line
        )
    }

    private static func inMenu(_ text: String, _ entry: NextUpEntry) -> NextUpEntry {
        var entry = entry
        entry.menuDetail = text
        return entry
    }

    static var snapshot: NextUpSnapshot {
        NextUpSnapshot(appName: appName, entries: NextUpBuilder.ranked(entries))
    }

    /// Bruma's two, for the menu.
    static var brumaSnapshot: NextUpSnapshot {
        NextUpSnapshot(appName: "Bruma", entries: [
            entry(
                "waiting.changes", (.reach, day(-2)), (.neutral, "arrow.up.circle"), "Send your 4 changes", "You made them 2 days ago", .reviewPush
            ),
            inMenu("It’s written in 8 languages", entry(
                "suggestions.field.subtitle", (.reach, day(-3)), (.ai, "sparkles"), "Add a subtitle in 8 languages", "It’s written",
                .acceptSuggestions([])
            )),
        ])
    }

    static let albaID = "6450100001"
    static let brumaID = "6450100002"
    static let cueID = "6450100003"

    /// "Next up · 10 things": Alba 8, Bruma 2, Cue nothing.
    static var menuSnapshot: MenuBarSnapshot {
        MenuBarSnapshot(
            checkLine: MenuBarDebugScenes.checkLine, reviewPushCount: 6,
            nextUp: [
                MenuBarNextUpApp(appID: albaID, appName: appName, snapshot: snapshot),
                MenuBarNextUpApp(appID: brumaID, appName: "Bruma", snapshot: brumaSnapshot),
                MenuBarNextUpApp(appID: cueID, appName: "Cue", snapshot: NextUpSnapshot(appName: "Cue", entries: [])),
            ]
        )
    }

    /// Free: Alba only; the other four are Pro.
    static var freeMenuSnapshot: MenuBarSnapshot {
        MenuBarSnapshot(
            checkLine: MenuBarDebugScenes.checkLine, reviewPushCount: 1,
            nextUp: [MenuBarNextUpApp(appID: albaID, appName: appName, snapshot: snapshot)],
            nextUpProLine: MenuBarNextUpApp.proLine(["Bruma", "Cue", "Lumen", "Tempo"])
        )
    }
}
#endif
