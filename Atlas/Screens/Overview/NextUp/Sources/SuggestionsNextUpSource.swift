//
//  SuggestionsNextUpSource.swift
//  Atlas
//

import Foundation

/// Open field suggestions (board 97), grouped so a repeated decision is
/// one item: the same Store Page field in many languages is “Subtitle
/// suggested in 14 languages · Accept All 14”; what's left goes by
/// language (“Portuguese (Brazil) subtitle and keywords suggested 4 days
/// ago · Review”); App Information's answers are one item.
struct SuggestionsNextUpSource: NextUpSource {
    /// The app's suggestions to review (`FieldSuggestionStore.toReview`).
    var suggestions: [FieldSuggestion]
    var calendar: Calendar = .current

    /// A field suggested in at least this many languages is one item.
    static let groupMinimum = 3

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        let store = suggestions.filter { if case .storePage = $0.target.scope { true } else { false } }
        let byField = Dictionary(grouping: store, by: \.target.field)
        var entries: [NextUpEntry] = []
        var grouped: Set<FieldSuggestion.ID> = []
        for field in ListingField.allCases {
            guard let members = byField[field.rawValue], members.count >= Self.groupMinimum else { continue }
            grouped.formUnion(members.map(\.id))
            entries.append(fieldEntry(field, members))
        }
        let rest = store.filter { !grouped.contains($0.id) }
        let byLocale = Dictionary(grouping: rest) { suggestion -> String in
            if case let .storePage(code) = suggestion.target.scope { return code }
            return ""
        }
        for (code, members) in byLocale.sorted(by: { $0.key < $1.key }) {
            entries.append(languageEntry(code, members, now: context.now))
        }
        let information = suggestions.filter { $0.target.scope.area == .appInformation }
        if let entry = informationEntry(information) { entries.append(entry) }
        return entries
    }

    private var suggestedPill: NextUpEntry.Pill {
        NextUpEntry.Pill(text: String(localized: "Suggested", comment: "kind:pill · Next up"), style: .machineTranslated)
    }

    /// Who brought them, when it's one source.
    private func source(of members: [FieldSuggestion]) -> String? {
        let titles = Set(members.map(\.source.title))
        return titles.count == 1 ? titles.first : nil
    }

    private func fieldEntry(_ field: ListingField, _ members: [FieldSuggestion]) -> NextUpEntry {
        let codes = members.compactMap { suggestion -> String? in
            if case let .storePage(code) = suggestion.target.scope { return code }
            return nil
        }
        let count = members.count
        return NextUpEntry(
            id: "suggestions.field.\(field.rawValue)",
            impact: .reach,
            date: members.map(\.createdAt).max() ?? .distantPast,
            tone: .ai,
            systemImage: "sparkles",
            title: String(localized: "\(field.title) suggested in \(count) languages", comment: "kind:title · Next up, one field suggested in many languages"),
            why: String(
                localized: "\(count) suggestions wait in Store Page; nothing changes until you accept them.",
                comment: "kind:description · Next up, suggestions to accept"
            ),
            pills: [suggestedPill],
            source: source(of: members),
            examples: ReviewRiskNextUpSource.examples(codes),
            action: NextUpAction(
                title: String(localized: "Accept All \(count)", comment: "kind:button · Next up, accepts a group of suggestions"),
                style: .tinted, effect: .acceptSuggestions(members.map(\.id))
            ),
            menuDetail: String(localized: "Suggested · Accept All \(count)", comment: "kind:description · menu bar, Next up line")
        )
    }

    private func languageEntry(_ code: String, _ members: [FieldSuggestion], now: Date) -> NextUpEntry {
        let language = StoreLocaleCatalog.locale(code: code)?.name ?? code
        let fields = ListingField.allCases.filter { field in members.contains { $0.target.field == field.rawValue } }.map(\.sentenceTitle)
        let what = fields.count <= 2
            ? fields.formatted(.list(type: .and))
            : String(localized: "\(fields.count) fields", comment: "kind:other · Next up, how many fields were suggested")
        let newest = members.map(\.createdAt).max() ?? now
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: newest), to: calendar.startOfDay(for: now)).day ?? 0
        let title = switch days {
        case ...0: String(localized: "\(language) \(what) suggested", comment: "kind:title · Next up, a language’s suggestions")
        case 1: String(localized: "\(language) \(what) suggested 1 day ago", comment: "kind:title · Next up, a language’s suggestions")
        default: String(localized: "\(language) \(what) suggested \(days) days ago", comment: "kind:title · Next up, a language’s suggestions")
        }
        let review = String(localized: "Review")
        return NextUpEntry(
            id: "suggestions.locale.\(code)",
            impact: .reach,
            date: newest,
            tone: .ai,
            systemImage: "sparkles",
            title: title,
            why: members.count == 1
                ? String(localized: "1 field waits in Store Page.", comment: "kind:description · Next up, a language’s suggestions")
                : String(localized: "\(members.count) fields wait in Store Page.", comment: "kind:description · Next up, a language’s suggestions"),
            pills: [suggestedPill],
            source: source(of: members),
            action: NextUpAction(title: review, style: .secondary, effect: .open(.storePage, .showLanguage(code))),
            menuDetail: String(localized: "Suggested · \(review)", comment: "kind:description · menu bar, Next up line")
        )
    }

    private func informationEntry(_ members: [FieldSuggestion]) -> NextUpEntry? {
        guard !members.isEmpty else { return nil }
        let review = String(localized: "Review")
        return NextUpEntry(
            id: "suggestions.appInformation",
            impact: .polish,
            date: members.map(\.createdAt).max() ?? .distantPast,
            tone: .ai,
            systemImage: "sparkles",
            title: members.count == 1
                ? String(localized: "1 App Information answer suggested", comment: "kind:title · Next up")
                : String(localized: "\(members.count) App Information answers suggested", comment: "kind:title · Next up"),
            why: String(localized: "Nothing changes until you accept them.", comment: "kind:description · Next up, suggestions to accept"),
            pills: [suggestedPill],
            source: source(of: members),
            action: NextUpAction(title: review, style: .secondary, effect: .open(.appInformation, .reviewFieldSuggestions(.appInformation))),
            menuDetail: String(localized: "Suggested · \(review)", comment: "kind:description · menu bar, Next up line")
        )
    }
}
