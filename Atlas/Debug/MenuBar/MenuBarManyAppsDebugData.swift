//
//  MenuBarManyAppsDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// A library with a lot waiting (board 103): six apps with Next up items,
/// one without, and "Needs you" lines of which three repeat Next up.
enum MenuBarManyAppsDebugData {
    static let habitatID = "6450100004"
    static let lumenID = "6450100005"
    static let paceID = "6450100006"
    static let tempoID = "6450100007"

    static var snapshot: MenuBarSnapshot {
        MenuBarSnapshot(
            needs: needs,
            checkLine: MenuBarDebugScenes.checkLine,
            reviewPushCount: 23,
            autoReplyPaused: false,
            nextUp: [
                app(NextUpDebugData.brumaID, "Bruma", NextUpDebugData.brumaSnapshot),
                app(NextUpDebugData.albaID, NextUpDebugData.appName, NextUpDebugData.snapshot),
                app(habitatID, "Habitat — Plant Care", NextUpDebugData.brumaSnapshot),
                app(lumenID, "Lumen Journal", NextUpDebugData.snapshot),
                app(paceID, "Pace — Interval Running", NextUpDebugData.brumaSnapshot),
                app(tempoID, "Tempo Metronome", NextUpDebugData.brumaSnapshot),
                app(NextUpDebugData.cueID, "Cue", NextUpSnapshot(appName: "Cue", entries: [])),
            ]
        )
    }

    private static func app(_ id: StoreApp.ID, _ name: String, _ snapshot: NextUpSnapshot) -> MenuBarNextUpApp {
        MenuBarNextUpApp(appID: id, appName: name, snapshot: snapshot)
    }

    private static let needs = [
        BackgroundNeed(
            id: "autopilot-\(tempoID)", title: "Choose the look for Tempo Metronome’s screenshots", detail: "Autopilot waits here",
            destination: .section(.screenshots, appID: tempoID), systemImage: "paintpalette"
        ),
        BackgroundNeed(
            id: "blocked-\(NextUpDebugData.albaID)", title: "Alba 1.2.2 can’t go to App Review yet", detail: "Alba · To submit, answer 4 questions.",
            destination: .version(appID: NextUpDebugData.albaID), systemImage: "exclamationmark.triangle", topic: .blocker
        ),
        BackgroundNeed(
            id: "approved-\(paceID)", title: "Pace 3.1 was approved", detail: "You chose to release it yourself · Release…",
            destination: .version(appID: paceID), systemImage: "checkmark.circle"
        ),
        BackgroundNeed(
            id: "reviews-\(NextUpDebugData.albaID)", title: "6 reviews need a reply", detail: "Alba · Replies are suggested in each language",
            destination: .section(.reviews, appID: NextUpDebugData.albaID), systemImage: "star.bubble", topic: .reviewReplies
        ),
        BackgroundNeed(
            id: "suggestions-\(habitatID)", title: "12 suggestions to review", detail: "Habitat — Plant Care · Nothing changes until you accept it",
            destination: .section(.overview, appID: habitatID), isSuggestion: true, systemImage: "sparkles", topic: .suggestions
        ),
    ]
}
#endif
