//
//  IdeasDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 121's ideas: the words and phrases Apple Ads would suggest for
/// Lumen Journal, and Lifestyle's most searched words. The numbers are made
/// up.
enum IdeasDebugData {
    /// Lumen's keywords in the design's order: 88 of 100.
    static let keywords = "journal,planner,diary,habit,mood,writing,gratitude,memories,mindful,self care,reflection"

    static let words = [
        idea("journal", 92), idea("diary", 88), idea("affirmations", 74), idea("notebook", 70), idea("therapy", 66), idea("wellness", 61),
        idea("prompts", 52), idea("daily", 50), idea("entries", 31),
    ]

    static let phrases = [idea("mood tracker", 84), idea("daily journal", 77), idea("bullet journal", 63), idea("five minute journal", 48)]

    static let lifestyle = [
        idea("recipes", 83), idea("horoscope", 71), idea("tattoo ideas", 64), idea("journal", 62), idea("home design", 59), idea("birthday", 51),
    ]

    static let otherCategory = [
        idea("calendar", 79), idea("notes", 74), idea("to do list", 66), idea("habit", 55), idea("widgets", 52), idea("focus timer", 40),
    ]

    /// The country's scores of the words that aren't among Lumen's.
    static let scores = [
        "affirmations": 52, "notebook": 49, "therapy": 45, "wellness": 41, "daily": 34, "entries": 24, "mood tracker": 54, "daily journal": 47,
        "bullet journal": 40, "five minute journal": 33, "tracker": 51, "bullet": 42, "five": 12, "minute": 14,
    ]

    private static func idea(_ text: String, _ popularity: Int) -> AppleAdsIdea {
        AppleAdsIdea(text: text, popularity: popularity)
    }
}
#endif
