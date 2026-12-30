//
//  AppInformationSuggestionSlot.swift
//  Atlas
//

import Foundation

/// What an App Information suggestion is for: a General, App Review or
/// Accessibility field, one of Apple's tags, an Age Rating question, an
/// Accessibility feature on one device, or App Privacy's User Privacy
/// Choices URL or Apple TV Privacy Policy in one language. Questions and
/// features take answers rather than text, so their cards show the answers
/// and have no Use and Edit. Answers are stored as `AgeRatingAnswer` raw
/// values, as `yes` or `no` for a feature, and as `shown` or `hidden`
/// for a tag.
enum AppInformationSuggestionSlot: Hashable, Sendable {
    case field(AppInformationSuggestionField)
    /// A tag by the name Apple gave it.
    case appTag(String)
    case ageRating(AgeRatingQuestion)
    case accessibility(DeviceFamily, AccessibilityFeature)
    case privacyChoicesURL(StoreLocale)
    /// The policy's text on tvOS, only for an app with a tvOS version.
    case appleTVPolicy(StoreLocale)

    /// A feature's stored answers.
    static let supported = "yes"
    static let unsupported = "no"

    /// A tag's stored states.
    static let shown = "shown"
    static let hidden = "hidden"

    /// The User Privacy Choices URL's key, App Store Connect's attribute.
    static let privacyChoicesField = AppInformationChangeBuilder.choicesURLAttribute
    /// The Apple TV Privacy Policy's.
    static let tvPolicyField = AppInformationChangeBuilder.tvPolicyAttribute

    init?(target: SuggestionTarget) {
        switch target.scope {
        case .storePage:
            return nil
        case .appInformation(page: AppInformationPage.appTags.rawValue):
            guard !target.field.isEmpty else { return nil }
            self = .appTag(target.field)
        case .appInformation(page: AppInformationPage.ageRating.rawValue):
            guard let question = AgeRatingQuestion(rawValue: target.field) else { return nil }
            self = .ageRating(question)
        case .appInformation:
            guard let field = AppInformationSuggestionField(rawValue: target.field), target.scope == .appInformation(field.page) else {
                return nil
            }
            self = .field(field)
        case let .accessibility(code):
            guard let family = DeviceFamily(rawValue: code), let feature = AccessibilityFeature(rawValue: target.field),
                  feature.isAvailable(on: family)
            else { return nil }
            self = .accessibility(family, feature)
        case let .appPrivacy(code):
            guard let locale = StoreLocaleCatalog.locale(code: code) else { return nil }
            switch target.field {
            case Self.privacyChoicesField: self = .privacyChoicesURL(locale)
            case Self.tvPolicyField: self = .appleTVPolicy(locale)
            default: return nil
            }
        }
    }

    var target: SuggestionTarget {
        switch self {
        case let .field(field): .appInformation(field)
        case let .appTag(name): SuggestionTarget(.appInformation(.appTags), field: name)
        case let .ageRating(question): SuggestionTarget(.appInformation(.ageRating), field: question.rawValue)
        case let .accessibility(family, feature): SuggestionTarget(.accessibility(family), field: feature.rawValue)
        case let .privacyChoicesURL(locale): SuggestionTarget(.appPrivacy(locale), field: Self.privacyChoicesField)
        case let .appleTVPolicy(locale): SuggestionTarget(.appPrivacy(locale), field: Self.tvPolicyField)
        }
    }

    var scope: SuggestionScope { target.scope }

    /// "Copyright", "Meditation", "Health or wellness topics", "VoiceOver".
    var title: String {
        switch self {
        case let .field(field): field.title
        case let .appTag(name): name
        case let .ageRating(question): question.title
        case let .accessibility(_, feature): feature.name
        case .privacyChoicesURL: String(localized: "User Privacy Choices URL")
        case .appleTVPolicy: AppInformationChangeBuilder.tvPolicyTitle
        }
    }

    /// Answered from a list of choices rather than typed.
    var isChoice: Bool {
        switch self {
        case .field, .privacyChoicesURL, .appleTVPolicy: false
        case .appTag, .ageRating, .accessibility: true
        }
    }

    /// A choice whose suggestion shows the whole card, with Now and
    /// Suggested (README-DS §22), not the compact row of the long lists of
    /// questions and features.
    var showsWholeCard: Bool {
        guard case .appTag = self else { return !isChoice }
        return true
    }

    /// What can't be edited after it goes in: choices and picked fields.
    /// The URLs on Accessibility and App Privacy are edited where they are.
    var canUseAndEdit: Bool {
        guard case let .field(field) = self else { return false }
        return !field.isPicked && field.page != .accessibility
    }

    /// The stored answers a question, feature or tag takes, in the picker's
    /// order; empty for a field.
    var choices: [String] {
        switch self {
        case .field, .privacyChoicesURL, .appleTVPolicy: []
        case let .ageRating(question): question.answers.map(\.rawValue)
        case .accessibility: [Self.supported, Self.unsupported]
        case .appTag: [Self.shown, Self.hidden]
        }
    }

    /// What the person reads: a category by name, an answer as "Yes" or
    /// "Infrequent". An unanswered question or feature reads "Not
    /// answered".
    func displayValue(_ value: String) -> String {
        switch self {
        case let .field(field):
            return field.displayValue(value)
        case .privacyChoicesURL, .appleTVPolicy:
            return value
        case .appTag:
            return AppTagCopy.state(isShown: value != Self.hidden)
        case .ageRating:
            guard !value.isEmpty else { return String(localized: "Not answered") }
            return AgeRatingAnswer(rawValue: value)?.title ?? value
        case .accessibility:
            switch value {
            case Self.supported: return String(localized: "Yes")
            case Self.unsupported: return String(localized: "No")
            default: return String(localized: "Not answered")
            }
        }
    }

    /// An assistant's value as it's stored: an answer by name ("Yes",
    /// "Infrequent"), raw value or, for Yes/No, a boolean, ignoring case;
    /// nil when it isn't one of the answers.
    func normalized(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch self {
        case let .field(field):
            return field.normalized(value)
        case .privacyChoicesURL, .appleTVPolicy:
            return value.trimmingCharacters(in: .whitespacesAndNewlines)
        case let .ageRating(question):
            let booleans = question.hasLevels ? [:] : ["true": AgeRatingAnswer.affirmative, "false": .negative]
            let answer = question.answers.first { [$0.rawValue.lowercased(), $0.title.lowercased()].contains(trimmed) } ?? booleans[trimmed]
            return answer?.rawValue
        case .accessibility:
            let answers = ["yes": Self.supported, "true": Self.supported, "no": Self.unsupported, "false": Self.unsupported]
            return answers[trimmed]
        case .appTag:
            if ["shown", "show", "visible", "yes", "true"].contains(trimmed) { return Self.shown }
            return ["hidden", "hide", "no", "false"].contains(trimmed) ? Self.hidden : nil
        }
    }

    /// "Yes, No" or "None, Infrequent, Frequent", for invalid_answer.
    var choiceList: String {
        choices.map(displayValue).joined(separator: ", ")
    }
}
