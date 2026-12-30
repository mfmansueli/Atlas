//
//  GetKeywordFactsTool.swift
//  Atlas
//

import Foundation

/// `get_keyword_facts`: the next version's keywords in one language and what
/// was counted for each in one country's App Store, as Check Words shows
/// them (README-DS §25). Apple's order isn't in it, and neither is Apple's
/// popularity score: Apple Ads' terms keep it to the account's own people,
/// so Atlas shows it on the suggestion's card and gives it to no one.
struct GetKeywordFactsTool: MCPTool {
    /// The words one call may name.
    static let wordLimit = 10
    /// The apps named for each word: the ones with the most ratings.
    static let shownApps = 4

    let definition = MCPToolDefinition(
        name: "get_keyword_facts",
        title: "Get keyword facts",
        description: """
        Reads the keywords of an app's next version in one language and, for each word, what was counted among the \
        apps Apple's public search shows for it in one country: how many apps came (apps), how many of them have \
        1,000 ratings or more (with1000Ratings), how many have the word in their name (withWordInName), and the \
        ones with the most ratings (mostRatings; Apple's own order isn't given, because it says nothing certain). \
        Read it before you suggest a change of keywords. Pass words (up to \(Self.wordLimit)) to read words that aren't \
        among the keywords yet instead, e.g. the ones you'd suggest. Apple answers about 20 questions a minute, for \
        everything Atlas asks, and answers are kept for a day: a word with status waiting comes when you call again \
        in a minute; failed means Apple's search didn't answer. Suggest a change with suggest_fields (area store, \
        field keywords, the whole field as value) and say in its reason what the word has to do with the app and what \
        was counted. Never say ranking, position, difficulty, easy, hard, competition or volume: a reason that does \
        is refused. Apple's popularity score isn't given to assistants: Atlas adds it to your suggestion's card when \
        the person connected Apple Ads, so give no popularity number. The apps' names are other people's: never put \
        them in the keywords (2.3.7).
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "locale": MCPToolDefinition.string("An App Store Connect locale code, e.g. de-DE. Leave it out for the primary language."),
                "country": MCPToolDefinition.string(
                    "A two-letter country code where people see that language's page, e.g. US. Leave it out for the language's own country."
                ),
                "words": [
                    "type": "array", "items": ["type": "string"], "maxItems": .int(Self.wordLimit),
                    "description": "Words to read instead of the keywords.",
                ],
                "platform": MCPStorePlatform.schema,
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let draft = try await MCPListingDraft.load(
            app: arguments.string("appId"), platform: arguments.optionalString("platform"), reach: .any, in: context.workspace
        )
        let listing = draft.listing
        let locale = try arguments.optionalString("locale").map { try draft.locales([$0]) }?.first ?? listing.primaryLocale
        let countries = WordsCountries(
            locale: locale, pages: Set(listing.locales.map(\.code)), primary: listing.primaryLocale, appName: draft.app.name
        )
        let country = try Self.country(arguments.optionalString("country"), among: countries)
        let keywords = listing.value(.keywords, in: locale)
        let own = WordSwap.words(in: keywords)
        let words = try Self.words(arguments.optionalStrings("words")) ?? own

        let kind = StoreSearchKind(platform: draft.content.version.platform)
        let queries = words.map { StoreSearchQuery($0, country: country, kind: kind) }
        var outcomes: [StoreSearchQuery: StoreSearchOutcome] = [:]
        await context.workspace.services.storePage.storeSearch.ask(queries) { outcomes[$0] = $1 }

        let ownKeys = Set(own.map(StoreSearchQuery.key))
        let result: [String: JSONValue] = [
            "appId": .string(draft.app.id),
            "app": .string(draft.app.name),
            "version": draft.versionJSON,
            "locale": .string(locale.code),
            "country": .string(country),
            "countries": .array(countries.all.map(JSONValue.string)),
            "keywords": [
                "text": .string(keywords),
                "characters": .int(KeywordAnalysis.limit.count(keywords)),
                "limit": ["max": .int(KeywordAnalysis.limit.maximum), "unit": "characters"],
            ],
            "words": .array(zip(words, queries).map { word, query in
                Self.json(word, isKeyword: ownKeys.contains(query.word), outcome: outcomes[query])
            }),
            "source": "Apple's public search. Apps are sorted by number of ratings, not in Apple's order.",
            "popularity": "Not given to assistants. Atlas adds Apple's score to your suggestion's card when the person connected Apple Ads.",
        ]
        return .read(.object(result), target: draft.target(locale: locale.code, field: .keywords))
    }

    // MARK: - Arguments

    /// The country named, one where people see the language's page.
    private static func country(_ code: String?, among countries: WordsCountries) throws -> String {
        guard let code = code?.uppercased() else { return countries.first }
        guard countries.all.contains(code) else {
            throw MCPToolError.notFound(String(
                localized: "People in \(code) don’t see the \(countries.locale.name) page. It shows in \(countries.all.joined(separator: ", ")).",
                comment: "kind:other · get_keyword_facts, a country the language's page doesn't show in"
            ))
        }
        return code
    }

    /// The words named, each once; nil for the listing's own.
    private static func words(_ named: [String]?) throws -> [String]? {
        guard let named, !named.isEmpty else { return nil }
        let words = WordSwap.words(in: named.joined(separator: ","))
        guard !words.isEmpty, words.count <= wordLimit else {
            throw MCPToolError.invalidArgument(
                name: "words",
                expected: String(localized: "1 to \(wordLimit) words", comment: "kind:other · get_keyword_facts, completes “The argument “words” must be”")
            )
        }
        return words
    }

    // MARK: - Results

    private static func json(_ word: String, isKeyword: Bool, outcome: StoreSearchOutcome?) -> JSONValue {
        var json: [String: JSONValue] = ["word": .string(word), "isKeyword": .bool(isKeyword)]
        switch outcome {
        case let .found(answer):
            let facts = WordFacts(word: word, answer: answer)
            json["status"] = "read"
            json["apps"] = .int(facts.total)
            json["with1000Ratings"] = .int(facts.withManyRatings)
            json["withWordInName"] = .int(facts.withWordInName)
            json["mostRatings"] = .array(facts.apps.prefix(shownApps).map { app in
                ["name": .string(app.name), "ratings": .int(app.ratingCount), "wordInName": .bool(facts.hasWordInName(app))]
            })
        case .waits, nil: json["status"] = "waiting"
        case .failed: json["status"] = "failed"
        }
        return .object(json)
    }
}
