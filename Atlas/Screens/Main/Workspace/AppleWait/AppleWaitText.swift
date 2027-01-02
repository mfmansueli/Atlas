//
//  AppleWaitText.swift
//  Atlas
//

import Foundation

/// Every word of a wait for Apple, for one section (README-DS §35): a short
/// one in words ("in about a minute"), a long one by the time as this Mac
/// writes it, "around 15:10" when Apple didn't say when.
struct AppleWaitText {
    var wait: AppleWait
    var section: AppWorkspaceSection
    /// When what's on the page was read; nil when that isn't known.
    var readAt: Date?
    var locale: Locale = .current
    var timeZone: TimeZone = .current

    // MARK: - Short

    /// The one sentence: over the grey rows, and under the section's title
    /// when its content is there. It starts as a push's does
    /// (`RateLimitRefusals.shortPauseText`).
    var sentence: String {
        wait.minutes > 1
            ? String(
                localized: "Paused: Apple asked for fewer requests. Resumes in about 2 minutes.",
                comment: "kind:status · a section waits for Apple; over its grey rows or under its title"
            )
            : String(
                localized: "Paused: Apple asked for fewer requests. Resumes in about a minute.",
                comment: "kind:status · a section waits for Apple; over its grey rows or under its title"
            )
    }

    // MARK: - Long

    /// "Paused until 15:10".
    var title: String {
        String(localized: "Paused until \(time)", comment: "kind:banner · a section waits for Apple; e.g. 15:10, or around 15:10")
    }

    /// Why, and from when what shows is.
    var message: String {
        guard let readAt else {
            return String(
                localized: "This key used up its requests to Apple for the hour. You can keep working.",
                comment: "kind:banner · a section waits for Apple"
            )
        }
        return AppleWaitSectionText(section: section).message(from: moment(readAt))
    }

    /// "Reviews load at 15:10", when the section was never read.
    var emptyTitle: String { AppleWaitSectionText(section: section).loads(at: time) }

    var emptyMessage: String {
        String(
            localized: "This key used up its requests to Apple for the hour. It goes on by itself, and what’s already here still works.",
            comment: "kind:empty-state · a section waits for Apple before its first read"
        )
    }

    /// "At 15:10, with the section you have open first."
    var resumes: String {
        String(
            localized: "At \(time), with the section you have open first.",
            comment: "kind:description · Why Atlas is waiting; e.g. 15:10, or around 15:10"
        )
    }

    // MARK: - The status line

    /// What the line under the section's title says; `isPageLoading` when
    /// nothing was read yet and the page shows grey rows.
    func status(isPageLoading: Bool) -> String {
        switch (wait.isLong, isPageLoading) {
        case (false, true): return AppleWaitSectionText(section: section).reading
        case (false, false): return sentence
        case (true, true):
            return String(localized: "Waiting for Apple until \(time)", comment: "kind:status · a section waits for its first read; e.g. 15:10, or around 15:10")
        case (true, false):
            guard let readAt else {
                return String(localized: "Updates at \(time)", comment: "kind:status · a section waits for Apple; e.g. 15:10, or around 15:10")
            }
            return String(
                localized: "From \(moment(readAt)) · updates at \(time)",
                comment: "kind:status · a section waits for Apple; when it was read, then when it reads again"
            )
        }
    }

    /// The same line for VoiceOver: a page that keeps its content says it's
    /// updating first.
    func spokenStatus(isPageLoading: Bool) -> String {
        wait.isLong || isPageLoading ? status(isPageLoading: isPageLoading) : spoken(loading: nil)
    }

    // MARK: - VoiceOver

    /// What VoiceOver hears, once. `loading` is what the page's grey rows
    /// say by themselves; nil when its content is there.
    func spoken(loading: String?) -> String {
        if let loading {
            return wait.isLong
                ? "\(emptyTitle). \(emptyMessage)"
                : "\(loading). \(sentence)"
        }
        return wait.isLong
            ? String(localized: "\(title). You can keep working.", comment: "kind:accessibility-label · Paused until 15:10")
            : String(localized: "Updating. \(sentence)", comment: "kind:accessibility-label · a section with content waits for Apple")
    }

    // MARK: - Times

    /// "15:10", or "around 15:10" when it's worked out.
    var time: String {
        let time = formatted(wait.until, date: .omitted)
        return wait.isEstimate ? String(localized: "around \(time)", comment: "kind:status · a time that isn’t exact, inside “Paused until …”") : time
    }

    /// "14:32", with the day when it wasn't the day the wait began.
    private func moment(_ date: Date) -> String {
        var calendar = Calendar.current
        calendar.timeZone = timeZone
        return formatted(date, date: calendar.isDate(date, inSameDayAs: wait.startedAt) ? .omitted : .abbreviated)
    }

    private func formatted(_ moment: Date, date: Date.FormatStyle.DateStyle) -> String {
        var style = Date.FormatStyle(date: date, time: .shortened)
        style.locale = locale
        style.timeZone = timeZone
        return moment.formatted(style)
    }
}
