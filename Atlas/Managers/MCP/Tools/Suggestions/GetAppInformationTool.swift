//
//  GetAppInformationTool.swift
//  Atlas
//

import Foundation

/// `get_app_information`: what `suggest_fields` works on for App
/// Information: General's copyright, categories (and Games
/// subcategories, the primary and the secondary category's), content
/// rights, streamlined purchasing, license agreement and release, Age Rating's questions,
/// Accessibility's features per device and its URL, App Privacy's User
/// Privacy Choices URL (and a tvOS app's policy text) per language, and App Review's contact, sign-in
/// (never the password) and notes, with App Store Connect's values where
/// they differ, the choices of picked fields and answers, and the open
/// suggestions.
struct GetAppInformationTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "get_app_information",
        title: "Get App Information for suggestions",
        description: """
        Reads an app's App Information in Atlas for suggestions, for the next version (when App Store Connect has \
        none, the one Atlas starts with its first change, which has the App Store's values): page general (copyright, \
        primaryCategory, secondaryCategory, gamesSubcategories, secondaryGamesSubcategories, contentRights, \
        streamlinedPurchasingEnabled, release), \
        page ageRating (one entry per question, with its answers; `due` has the ones Apple wants from every app by a day), \
        page accessibility (per device, one entry per feature with Apple's meaning, answered Yes or No, and the app's \
        accessibilityUrl in `url`), page appPrivacy (the User Privacy Choices URL, privacyChoicesUrl, per language in \
        `locales`; for an app with a tvOS version also privacyPolicyText, the policy's whole text for Apple TV, which Apple \
        requires) and page review (contactFirstName, contactLastName, contactPhone, contactEmail, demoAccountRequired, \
        demoAccountName, notes). The four contact fields are a \
        person's name, phone and email: without include: ["reviewContact"] each only says whether it's set (`isSet`). \
        contactPhone starts with + and the country code, and notes is limited in UTF-8 bytes. Every other field has its current \
        value, App Store Connect's (`live`) where it differs, \
        its limit, and whether it's locked (Apple has the version); an unanswered question or \
        feature has value null. Categories, both Games subcategory fields, contentRights and release are picked from \
        `choices`, by id. gamesSubcategories (up to two, comma-separated, e.g. "GAMES_PUZZLE,GAMES_WORD"; "" clears them) \
        can be suggested only while the primary category is GAMES, and secondaryGamesSubcategories (the same, from \
        choices.gamesSubcategories) only while the secondary category is GAMES (`available`). demoAccountRequired is App Review's \
        "Sign-in required", yes or no; demoAccountName is the demo account's user name. The demo account's \
        password is never read or suggested: the person types it in Atlas. accessibilityUrl is one for the whole \
        app (every device), and privacyChoicesUrl is set per language: suggest it with page appPrivacy and that \
        locale. Both are optional full https:// URLs. \
        contentRights is Apple's "\(ContentRights.appleQuestion)" (its `question`), for the whole app: \
        third-party content is anything the developer doesn't own, such as fonts, images, sounds or music \
        bundled under a license, or content from other services or other people that the app shows or \
        reaches. Suggest USES_THIRD_PARTY_CONTENT (Apple's "Yes, … and I have the necessary rights") when \
        the project has any and it's licensed or permitted, saying in the reason what it is; the person then \
        confirms the rights in Atlas (`rightsConfirmed`). Suggest DOES_NOT_USE_THIRD_PARTY_CONTENT only when \
        everything the app shows is the developer's own. \
        streamlinedPurchasingEnabled, yes or no, is whether people buy the subscriptions the App Store shows right there \
        (yes, Apple's default) or are sent to the app to finish: suggest no only when the version on the App Store handles \
        StoreKit's PurchaseIntent. \
        `licenseAgreement` is the app's: kind standard (Apple's) or own, with how it starts (its whole `text` with \
        include: ["licenseAgreement"]), its length and its `territories`; change it with propose_license_agreement. \
        `encryptionDeclaration`, for encryption that isn't exempt, is its state at Apple, its document's and what's \
        missing: read more with get_export_compliance and change it with propose_export_compliance. \
        `suggestions` lists \
        the ones already open with their source. App Store Connect won't create review details without a \
        contact email: when the review contact is empty, suggest it from what the project shows (a support or \
        contact email in the app or its docs, or the git author's name and email), and never make up a phone \
        number. The tags Apple gave the app are read with get_app_tags. Send suggestions with suggest_fields. Pass `version` with \
        the one on the App Store to read its values. accessibilityUrl belongs to the app, not to a version: it's never \
        locked.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "version": MCPToolDefinition.string(
                    "A version, e.g. 1.2. Leave it out for the next one."
                ),
                "include": MCPReviewContact.property(alsoTaking: [
                    MCPLicenseAgreement.part: "the whole text of the app's own license agreement, not only how it starts.",
                ]),
            ],
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let draft = try await MCPAppInformationDraft.load(
            app: arguments.string("appId"), version: arguments.optionalString("version"), reach: .any, in: context.workspace,
            includesPrivacyURLs: true
        )
        let withContact = try MCPReviewContact.isIncluded(arguments, alsoTaking: [MCPLicenseAgreement.part])
        let withLicense = try arguments.optionalStrings("include")?.contains(MCPLicenseAgreement.part) == true
        let open = context.workspace.suggestions?.open(for: draft.app.id, area: .appInformation) ?? []
        let pages = AppInformationSuggestionField.pages.map { page -> JSONValue in
            let fields = AppInformationSuggestionField.fields(on: page).map { field in
                (field.rawValue, Self.entry(for: field, in: draft, withContact: withContact))
            }
            return [
                "page": .string(SuggestFieldsTool.mcpPageName(page.rawValue)),
                "fields": .object(Dictionary(uniqueKeysWithValues: fields)),
            ]
        }
        let result: JSONValue = await [
            "appId": .string(draft.app.id),
            "app": .string(draft.app.name),
            "version": draft.versionJSON,
            "pages": .array(pages + [Self.ageRating(in: draft), Self.accessibility(in: draft), Self.appPrivacy(in: draft)]),
            "choices": [
                "categories": .array(AppCategory.all.map { ["id": .string($0.id), "name": .string($0.name)] }),
                "gamesSubcategories": .array(AppCategory.gamesSubcategories.map { ["id": .string($0.id), "name": .string($0.name)] }),
                "release": .array(ReleaseOption.allCases.map { ["id": .string($0.rawValue), "name": .string($0.title)] }),
                "contentRights": .array(ContentRights.allCases.map(\.mcpChoice)),
            ],
            "suggestions": .array(open.map { $0.json(withContact: withContact) }),
            // One that can't be read doesn't hold back the rest.
            "licenseAgreement": (try? MCPLicenseAgreement.load(draft.app, in: context))?.json(withText: withLicense) ?? ["available": false],
            "encryptionDeclaration": Self.encryptionDeclaration(in: draft, context: context),
        ]
        return .read(result, target: draft.target(nil))
    }

    /// Export Compliance's declaration, or null when the encryption is
    /// exempt or not answered.
    private static func encryptionDeclaration(in draft: MCPAppInformationDraft, context: MCPToolContext) -> JSONValue {
        let state = MCPExportComplianceState(
            app: draft.app, content: draft.content, builder: draft.builder, notes: context.workspace.services.appInformation.notes.notes(for: draft.app.id),
            queue: context.workspace.changes
        )
        return state.declarationState.map(MCPExportComplianceState.json) ?? .null
    }

    private static func entry(for field: AppInformationSuggestionField, in draft: MCPAppInformationDraft, withContact: Bool) -> JSONValue {
        let value = draft.value(field)
        guard withContact || !field.isReviewContact else {
            return [
                "isSet": .bool(!value.trimmingCharacters(in: .whitespaces).isEmpty),
                "locked": .bool(draft.isLocked(field)),
                "hidden": .string(MCPReviewContact.hiddenNote),
            ]
        }
        var entry: [String: JSONValue] = [
            "value": .string(value),
            "locked": .bool(draft.isLocked(field)),
            "limit": field.limit?.mcpJSON ?? .null,
        ]
        if field.isPicked, !value.isEmpty { entry["name"] = .string(field.displayValue(value)) }
        if field == .gamesSubcategories || field == .secondaryGamesSubcategories {
            entry["available"] = .bool(draft.slots.canSuggest(.field(field)))
            entry["max"] = 2
        }
        let live = draft.liveValue(field)
        if live != value { entry["live"] = .string(live) }
        if field == .contentRights {
            entry["question"] = .string(ContentRights.appleQuestion)
            if value == ContentRights.usesThirdPartyContent.rawValue { entry["rightsConfirmed"] = .bool(draft.general.rightsConfirmed) }
        }
        return .object(entry)
    }

    /// Every question, or `available: false` before App Store Connect has a
    /// questionnaire for the app.
    private static func ageRating(in draft: MCPAppInformationDraft) -> JSONValue {
        let questions = AgeRatingQuestion.allCases.map { question in
            var entry = answerEntry(.ageRating(question), in: draft)
            entry["title"] = .string(question.title)
            return (question.rawValue, JSONValue.object(entry))
        }
        let unanswered = AgeRatingQuestion.allCases.filter { draft.slots.value(.ageRating($0)).isEmpty }
        return [
            "page": .string(AppInformationPage.ageRating.rawValue),
            "available": .bool(draft.slots.canSuggest(.ageRating(.wellness))),
            "questions": .object(Dictionary(uniqueKeysWithValues: questions)),
            "due": AgeRatingDeadline(unanswered: unanswered, now: .now)?.mcpJSON ?? .null,
        ]
    }

    /// One entry per device the app runs on, with the features asked there.
    private static func accessibility(in draft: MCPAppInformationDraft) -> JSONValue {
        let devices = draft.slots.accessibilityFamilies.map { family -> JSONValue in
            let features = family.features.map { feature in
                var entry = answerEntry(.accessibility(family, feature), in: draft)
                entry["name"] = .string(feature.name)
                entry["meaning"] = .string(feature.meaning)
                return (feature.rawValue, JSONValue.object(entry))
            }
            return [
                "device": .string(family.mcpName),
                "name": .string(family.name),
                "declared": .bool(draft.slots.card(for: family)?.shown != nil),
                "hasDraft": .bool(draft.slots.card(for: family)?.draftID != nil),
                "draftDeletionWaits": .bool(draft.slots.card(for: family)?.isDeletionQueued == true),
                "features": .object(Dictionary(uniqueKeysWithValues: features)),
            ]
        }
        return [
            "page": .string(AppInformationPage.accessibility.rawValue),
            "available": .bool(draft.slots.accessibility != nil),
            "devices": .array(devices),
            "url": draft.slots.accessibility == nil ? .null : .object(urlEntry(.field(.accessibilityURL), in: draft)),
        ]
    }

    /// The User Privacy Choices URL, and a tvOS app's Apple TV Privacy
    /// Policy, in each language App Privacy has, or
    /// `available: false` when the URLs couldn't be read.
    private static func appPrivacy(in draft: MCPAppInformationDraft) -> JSONValue {
        let locales = draft.slots.privacyLocales.map { locale -> JSONValue in
            var fields = [AppInformationSuggestionSlot.privacyChoicesField: JSONValue.object(urlEntry(.privacyChoicesURL(locale), in: draft))]
            if draft.slots.privacyURLs?.hasTVOS == true {
                fields[AppInformationSuggestionSlot.tvPolicyField] = .object(urlEntry(.appleTVPolicy(locale), in: draft))
            }
            return ["locale": .string(locale.code), "name": .string(locale.name), "fields": .object(fields)]
        }
        return [
            "page": .string(AppInformationPage.appPrivacy.rawValue),
            "available": .bool(draft.slots.privacyURLs != nil),
            "locales": .array(locales),
        ]
    }

    /// A URL's `value` ("" when there's none) and `live` where it differs.
    private static func urlEntry(_ slot: AppInformationSuggestionSlot, in draft: MCPAppInformationDraft) -> [String: JSONValue] {
        let value = draft.slots.value(slot)
        var entry: [String: JSONValue] = ["value": .string(value), "locked": false]
        let live = draft.slots.liveValue(slot)
        if live != value { entry["live"] = .string(live) }
        return entry
    }

    /// `value` and `live` by name ("Yes", "Infrequent"; null when
    /// unanswered) and the answers it takes.
    private static func answerEntry(_ slot: AppInformationSuggestionSlot, in draft: MCPAppInformationDraft) -> [String: JSONValue] {
        func name(_ value: String) -> JSONValue { value.isEmpty ? .null : .string(slot.displayValue(value)) }
        let value = draft.slots.value(slot)
        var entry: [String: JSONValue] = [
            "value": name(value),
            "answers": .array(slot.choices.map { .string(slot.displayValue($0)) }),
        ]
        let live = draft.slots.liveValue(slot)
        if live != value { entry["live"] = name(live) }
        return entry
    }
}
