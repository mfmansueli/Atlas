//
//  WelcomeStage.swift
//  Atlas
//

import Foundation

/// Where the first run is: Welcome, then Connect (Get Started); once the
/// key is saved, what an own key can't do, and who writes suggestions.
/// Reading your apps comes after, from the main window.
enum WelcomeStage: Hashable, Sendable {
    case welcome
    case connect
    /// "Connected with your own key" (board 113).
    case limits(KeyAccessCheck)
    /// "Who writes your suggestions?" (board 113).
    case writer

    /// Welcome first, unless there's something to say about the saved
    /// keys (they couldn't be read), which only Connect shows.
    static func initial(hasNotice: Bool) -> WelcomeStage {
        hasNotice ? .connect : .welcome
    }

    /// After Connect saved a key: a team key goes straight to step 2.
    static func next(after key: ConnectedKey) -> WelcomeStage {
        key.kind == .individual ? .limits(key.check) : .writer
    }
}
