//
//  NextUpDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 97's sample Next up: Alba 1.2.2 blocked by 4 answers, then
/// revenue, reach and polish, in the board's words.
enum NextUpDebugData {
    static let appName = "Alba"
    /// Nov 29, 2026, 14:32: the board's day.
    static let now = Date(timeIntervalSince1970: 1_795_962_720)

    static func day(_ offset: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: now) ?? now
    }

    static var entries: [NextUpEntry] {
        [
            NextUpEntry(
                id: "blocker.1.2.2", impact: .blocksAppReview, date: .distantFuture, tone: .warn, systemImage: "exclamationmark.triangle.fill",
                title: "1.2.2 can’t be submitted", why: "3 Age Rating questions and App Compliance have no answer yet.",
                pills: [NextUpEntry.Pill(text: "4 answers", style: .warning)],
                action: NextUpAction(title: "Answer…", style: .tinted, effect: .open(.appInformation, .openAppInformationPage(.ageRating))),
                menuDetail: "4 answers · Answer…"
            ),
            NextUpEntry(
                id: "risk.storeTexts:whatsNew.version", impact: .blocksAppReview, date: day(-1), tone: .warn, systemImage: "exclamationmark.triangle",
                title: "What’s New names 1.2.1 in 14 languages", why: "App Review rejects notes that name another version.",
                pills: [NextUpEntry.Pill(text: "Suggested", style: .machineTranslated)], source: "Built-in", howSure: .sure,
                examples: NextUpEntry.Examples(
                    summary: "German, French, Italian and 11 more",
                    all: ["German", "French", "Italian", "Spanish", "Japanese", "Korean", "Dutch", "Swedish", "Danish", "Polish", "Turkish",
                          "Czech", "Finnish", "Norwegian"]
                ),
                action: NextUpAction(title: "Accept All 14", style: .tinted, effect: .acceptSuggestions([])),
                menuDetail: "Suggested · Accept All 14"
            ),
            NextUpEntry(
                id: "waiting.prices", impact: .revenue, date: day(-6), tone: .accent, systemImage: "tag",
                title: "US price −60% waiting 6 days", why: "$4.99 → $1.99 has been in Review & Push since Nov 23.",
                pills: [NextUpEntry.Pill(text: "Not pushed", style: .accent)],
                action: NextUpAction(title: "Review…", style: .tinted, effect: .reviewPush),
                menuDetail: "In Review & Push · Review…"
            ),
            NextUpEntry(
                id: "suggestions.locale.pt-BR", impact: .reach, date: day(-4), tone: .ai, systemImage: "sparkles",
                title: "pt-BR subtitle and keywords suggested 4 days ago", why: "2 fields wait in Store Page.",
                pills: [NextUpEntry.Pill(text: "Suggested", style: .machineTranslated)], source: "Claude Code",
                action: NextUpAction(title: "Review", style: .secondary, effect: .open(.storePage, .showLanguage("pt-BR"))),
                menuDetail: "Suggested · Review"
            ),
            NextUpEntry(
                id: "risk.links:supportURL.missing", impact: .reach, date: day(-5), tone: .warn, systemImage: "link",
                title: "22 languages miss the support URL", why: "Those pages show no Support link; App Review asks for one.",
                source: "Built-in", howSure: .sure,
                examples: NextUpEntry.Examples(summary: "German, French, Italian and 19 more", all: ["German", "French", "Italian"]),
                action: NextUpAction(title: "Copy English to All", style: .tinted, effect: .copyPrimaryField(.supportURL, locales: [])),
                menuDetail: "App Links · Copy English to All"
            ),
            NextUpEntry(
                id: "reviews.replies", impact: .reach, date: day(-7), tone: .ai, systemImage: "star.bubble",
                title: "2 reviews need a reply", why: "Replies are suggested in each language; nothing is sent until you send it.",
                pills: [NextUpEntry.Pill(text: "Suggested", style: .machineTranslated)],
                action: NextUpAction(title: "Review", style: .secondary, effect: .open(.reviews, nil)),
                menuDetail: "Replies are suggested · Review"
            ),
            NextUpEntry(
                id: "risk.links:privacy", impact: .polish, date: day(-2), tone: .neutral, systemImage: "link",
                title: "Privacy Policy URL opens an old page", why: "It redirects twice before it loads.", source: "Built-in", howSure: .fairlySure,
                action: NextUpAction(title: "Edit…", style: .secondary, effect: .open(.appInformation, .openAppInformationPage(.general))),
                menuDetail: "App Links · Edit…"
            ),
            NextUpEntry(
                id: "finding.keywords", impact: .polish, date: day(-3), tone: .neutral, systemImage: "chart.line.uptrend.xyaxis",
                title: "Keywords repeat the name in 5 languages", why: "Apple already matches the name; those 5 lose 40 characters.",
                source: "Built-in", howSure: .sure,
                action: NextUpAction(title: "Open Store Page", style: .secondary, effect: .open(.storePage, nil)),
                menuDetail: "From Analytics · Open Store Page"
            ),
        ]
    }

    static var snapshot: NextUpSnapshot {
        NextUpSnapshot(appName: appName, entries: NextUpBuilder.ranked(entries))
    }

    /// Ten things: Show 4 More.
    static var moreSnapshot: NextUpSnapshot {
        var entries = entries
        entries.append(NextUpEntry(
            id: "section.inAppEvents", impact: .reach, date: day(-8), tone: .ai, systemImage: AppWorkspaceSection.inAppEvents.systemImage,
            title: "6 suggestions in In-App Events", why: "Nothing changes until you accept them.",
            pills: [NextUpEntry.Pill(text: "Suggested", style: .machineTranslated)],
            action: NextUpAction(title: "Review", style: .secondary, effect: .open(.inAppEvents, nil)), menuDetail: "Suggested · Review"
        ))
        entries.append(NextUpEntry(
            id: "section.screenshots", impact: .reach, date: day(-9), tone: .ai, systemImage: AppWorkspaceSection.screenshots.systemImage,
            title: "3 suggestions in Screenshots", why: "Nothing changes until you accept them.",
            pills: [NextUpEntry.Pill(text: "Suggested", style: .machineTranslated)],
            action: NextUpAction(title: "Review", style: .secondary, effect: .open(.screenshots, nil)), menuDetail: "Suggested · Review"
        ))
        return NextUpSnapshot(appName: appName, entries: NextUpBuilder.ranked(entries))
    }

    /// Bruma's two, for the menu.
    static var brumaSnapshot: NextUpSnapshot {
        NextUpSnapshot(appName: "Bruma", entries: [
            NextUpEntry(
                id: "waiting.changes", impact: .reach, date: day(-2), tone: .accent, systemImage: "arrow.up.circle",
                title: "4 changes waiting 2 days", why: nil, pills: [],
                action: NextUpAction(title: "Review…", style: .tinted, effect: .reviewPush), menuDetail: "In Review & Push · Review…"
            ),
            NextUpEntry(
                id: "suggestions.field.subtitle", impact: .reach, date: day(-3), tone: .ai, systemImage: "sparkles",
                title: "Subtitle suggested in 8 languages", why: nil, pills: [],
                action: NextUpAction(title: "Accept All 8", style: .tinted, effect: .acceptSuggestions([])), menuDetail: "Suggested · Accept All 8"
            ),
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
