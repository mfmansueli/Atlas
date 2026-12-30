//
//  SuggestionsNextUpSource.swift
//  Atlas
//

import Foundation

/// The suggestions waiting on the App Store page and in App Information: a
/// field written in many languages is one row, the rest one per language.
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
            entries.append(fieldEntry(field, members, now: context.now))
        }
        let rest = store.filter { !grouped.contains($0.id) }
        let byLocale = Dictionary(grouping: rest) { Self.locale(of: $0) ?? "" }
        for (code, members) in byLocale.sorted(by: { $0.key < $1.key }) {
            entries.append(languageEntry(code, members, context: context))
        }
        let information = suggestions.filter { $0.target.scope.area == .appInformation }
        if let entry = informationEntry(information, now: context.now) { entries.append(entry) }
        return entries
    }

    private static func locale(of suggestion: FieldSuggestion) -> String? {
        if case let .storePage(code) = suggestion.target.scope { return code }
        return nil
    }

    // MARK: - Who and when

    private func assistant(_ members: [FieldSuggestion]) -> String? {
        let names = Set(members.map { suggestion -> String? in
            suggestion.source == .builtIn ? nil : suggestion.source.title
        })
        return names.count == 1 ? names.first ?? nil : nil
    }

    private func source(of members: [FieldSuggestion]) -> OverviewRowSource {
        OverviewRowSource(assistant: assistant(members), howSure: members.compactMap(\.layers?.confidence).min { $0.rawValue < $1.rawValue })
    }

    /// "Claude Code wrote it 4 days ago."
    private func written(_ members: [FieldSuggestion], now: Date) -> String {
        let newest = members.map(\.createdAt).max() ?? now
        let age = NextUpAge.text(NextUpAge.days(since: newest, now: now, calendar: calendar))
        let who = assistant(members) ?? "Atlas"
        if SampleStage.isOpen {
            return members.count == 1
                ? String(localized: "It came with the sample.", comment: "kind:description · an open Overview row")
                : String(localized: "They came with the sample.", comment: "kind:description · an open Overview row")
        }
        return members.count == 1
            ? String(localized: "\(who) wrote it \(age).", comment: "kind:description · an open Overview row; who, then “today” or “4 days ago”")
            : String(localized: "\(who) wrote them \(age).", comment: "kind:description · an open Overview row; who, then “today” or “4 days ago”")
    }

    // MARK: - One field, many languages

    private func fieldEntry(_ field: ListingField, _ members: [FieldSuggestion], now: Date) -> NextUpEntry {
        let count = members.count
        let line = String(localized: "Written in \(count) languages", comment: "kind:description · an Overview row, one field suggested in many languages")
        let accept = String(
            localized: "They go to Review & Push together, where you check them before they’re sent.",
            comment: "kind:description · an open Overview row, one field suggested in many languages"
        )
        return NextUpEntry(
            impact: .reach,
            date: members.map(\.createdAt).max() ?? .distantPast,
            row: OverviewRowContent(
                id: "suggestions.field.\(field.rawValue)", tone: .ai, lead: .symbol("globe"),
                title: String(
                    localized: "Use the new \(field.sentenceTitle) in \(count) languages",
                    comment: "kind:title · an Overview row, one field suggested in many languages; the field, e.g. “promotional text”"
                ),
                line: line,
                detail: OverviewRowContent.Detail(
                    why: commonReason(members), next: "\(written(members, now: now)) \(accept)",
                    more: OverviewRiskText.names(members.compactMap(Self.locale)), source: source(of: members),
                    actionTitle: String(localized: "Accept All \(count)", comment: "kind:button · an open Overview row, accepts a group of suggestions"),
                    action: .effect(.acceptSuggestions(members.map(\.id))), canPutOff: true
                )
            ),
            menuDetail: line
        )
    }

    /// The reason, when it's the same for every language.
    private func commonReason(_ members: [FieldSuggestion]) -> String? {
        let reasons = Set(members.map(\.reason))
        return reasons.count == 1 ? reasons.first.flatMap { $0.isEmpty ? nil : $0 } : nil
    }

    // MARK: - One language

    private func languageEntry(_ code: String, _ members: [FieldSuggestion], context: NextUpContext) -> NextUpEntry {
        let language = StoreLocaleCatalog.locale(code: code)?.name ?? code
        let fields = ListingField.allCases.filter { field in members.contains { $0.target.field == field.rawValue } }
        let isNew = context.hasLanguage(code) == false
        let what = fields.count <= 2
            ? fields.map(\.sentenceTitle).formatted(.list(type: .and))
            : String(localized: "\(fields.count) texts", comment: "kind:other · an Overview row, how many texts a language got; starts the line “… are written”")
        // "Keywords" is a plural by itself.
        let line = fields.count == 1 && fields != [.keywords]
            ? String(localized: "The \(what) is written", comment: "kind:description · an Overview row, a text to read; a field, e.g. “promotional text”")
            : String(localized: "\(Self.capitalized(what)) are written", comment: "kind:description · an Overview row, texts to read; e.g. “Subtitle and keywords”")
        return NextUpEntry(
            impact: .reach,
            date: members.map(\.createdAt).max() ?? context.now,
            row: OverviewRowContent(
                id: "suggestions.locale.\(code)", tone: .ai, lead: .symbol("globe"),
                title: title(language: language, code: code, fields: fields, isNew: isNew, context: context),
                line: line,
                detail: OverviewRowContent.Detail(
                    why: isNew
                        ? String(localized: "People who use \(language) see your page in another language today.", comment: "kind:why · an open Overview row, a new language")
                        : commonReason(members),
                    next: "\(written(members, now: context.now)) " + (members.count == 1
                        ? String(localized: "Read it and accept it if you like it.", comment: "kind:description · an open Overview row, a text to read")
                        : String(localized: "Read them and accept what you like.", comment: "kind:description · an open Overview row, texts to read")),
                    source: source(of: members), actionTitle: readTitle(members.count),
                    action: .effect(.open(.storePage, .showLanguage(code))), canPutOff: true
                )
            ),
            menuDetail: line
        )
    }

    /// "Add Italian", "Add promotional text in Italian", "Read new texts
    /// in Italian".
    private func title(language: String, code: String, fields: [ListingField], isNew: Bool, context: NextUpContext) -> String {
        if isNew { return String(localized: "Add \(language)", comment: "kind:title · an Overview row, a language the App Store page doesn’t have") }
        guard fields.count == 1, let field = fields.first else {
            return String(localized: "Read new texts in \(language)", comment: "kind:title · an Overview row, a language’s suggestions")
        }
        let isEmpty = context.texts != nil && context.text(field, in: code)?.isEmpty != false
        return isEmpty
            ? String(localized: "Add \(field.sentenceTitle) in \(language)", comment: "kind:title · an Overview row, a text a language doesn’t have")
            : String(localized: "Read new \(field.sentenceTitle) in \(language)", comment: "kind:title · an Overview row, one text suggested in a language")
    }

    private func readTitle(_ count: Int) -> String {
        switch count {
        case 1: String(localized: "Read It", comment: "kind:button · an open Overview row, a suggested text")
        case 2: String(localized: "Read Both", comment: "kind:button · an open Overview row, two suggested texts")
        default: String(localized: "Read All \(count)", comment: "kind:button · an open Overview row, suggested texts")
        }
    }

    private static func capitalized(_ text: String) -> String {
        text.prefix(1).localizedUppercase + text.dropFirst()
    }

    // MARK: - App Information

    /// Answers and texts of App Information: they're read there.
    private func informationEntry(_ members: [FieldSuggestion], now: Date) -> NextUpEntry? {
        guard !members.isEmpty else { return nil }
        let line = SectionCountsNextUpSource.line(members.count)
        return NextUpEntry(
            impact: .polish,
            date: members.map(\.createdAt).max() ?? now,
            row: OverviewRowContent(
                id: "suggestions.appInformation", tone: .ai, lead: .symbol("info.circle"),
                title: members.count == 1
                    ? String(localized: "Read 1 suggestion in App Information", comment: "kind:title · an Overview row")
                    : String(localized: "Read \(members.count) suggestions in App Information", comment: "kind:title · an Overview row"),
                line: line, action: .effect(.open(.appInformation, .reviewFieldSuggestions(.appInformation)))
            ),
            menuDetail: line
        )
    }
}
