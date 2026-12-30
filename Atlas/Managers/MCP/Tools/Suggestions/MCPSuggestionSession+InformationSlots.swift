//
//  MCPSuggestionSession+InformationSlots.swift
//  Atlas
//

import Foundation

// Which App Information field, question, feature, URL or tag an item names.
extension MCPSuggestionSession {
    /// What an item names: a General or App Review field (on any page when
    /// it names none), an Age Rating question, a feature on the device it
    /// names (the only one, when the app has one) or the accessibility URL,
    /// a language's User Privacy Choices URL or Apple TV Privacy Policy, or
    /// one of Apple's tags.
    static func slot(of item: MCPSuggestionItem, in draft: MCPAppInformationDraft) throws(MCPSuggestionRefusal) -> AppInformationSuggestionSlot {
        let page = item.page.flatMap(SuggestFieldsTool.page(named:))
        switch page {
        case .ageRating:
            guard let question = AgeRatingQuestion.allCases.first(where: { $0.rawValue.caseInsensitiveCompare(item.field) == .orderedSame }) else {
                throw .unknownField(item.field, known: AgeRatingQuestion.allCases.map(\.rawValue))
            }
            return .ageRating(question)
        case .accessibility:
            return try accessibilitySlot(of: item, in: draft)
        case .appPrivacy:
            return try privacySlot(of: item, in: draft)
        case .appTags:
            return try tagSlot(of: item, in: draft)
        default:
            let field = AppInformationSuggestionField.allCases.first { $0.isNamed(item.field) }
            guard let field, page == nil || page == field.page else {
                throw .unknownField(item.field, known: AppInformationSuggestionField.allCases.filter { page == nil || $0.page == page }.map(\.rawValue))
            }
            return .field(field)
        }
    }

    /// The accessibility URL, the app's for every device, or a feature on
    /// the device the item names.
    private static func accessibilitySlot(
        of item: MCPSuggestionItem,
        in draft: MCPAppInformationDraft
    ) throws(MCPSuggestionRefusal) -> AppInformationSuggestionSlot {
        let unread = String(localized: "\(draft.app.name)’s accessibility couldn’t be read.")
        if AppInformationSuggestionField.accessibilityURL.isNamed(item.field) {
            guard draft.slots.accessibility != nil else { throw .invalidValue(unread) }
            return .field(.accessibilityURL)
        }
        let families = draft.slots.accessibilityFamilies
        guard !families.isEmpty else { throw .invalidValue(unread) }
        let devices = families.map(\.mcpName).joined(separator: ", ")
        guard let family = item.device.flatMap(DeviceFamily.init(mcpName:)) ?? (families.count == 1 ? families.first : nil) else {
            throw .invalidValue(String(localized: "Accessibility suggestions need a device: \(devices)."))
        }
        guard families.contains(family) else {
            throw .invalidValue(String(localized: "\(draft.app.name) doesn’t run on \(family.name). Its devices are \(devices)."))
        }
        guard let feature = family.features.first(where: { $0.rawValue.caseInsensitiveCompare(item.field) == .orderedSame }) else {
            throw .unknownField(item.field, known: family.features.map(\.rawValue))
        }
        return .accessibility(family, feature)
    }

    /// The User Privacy Choices URL, or a tvOS app's Apple TV Privacy
    /// Policy, in the language the item names, one App Privacy has.
    private static func privacySlot(of item: MCPSuggestionItem, in draft: MCPAppInformationDraft) throws(MCPSuggestionRefusal) -> AppInformationSuggestionSlot {
        let fields = [AppInformationSuggestionSlot.privacyChoicesField, AppInformationSuggestionSlot.tvPolicyField]
        guard let field = fields.first(where: { $0.caseInsensitiveCompare(item.field) == .orderedSame }) else {
            throw .unknownField(item.field, known: fields)
        }
        guard let urls = draft.slots.privacyURLs else {
            throw .invalidValue(String(localized: "\(draft.app.name)’s privacy URLs couldn’t be read."))
        }
        let isTVPolicy = field == AppInformationSuggestionSlot.tvPolicyField
        guard !isTVPolicy || urls.hasTVOS else {
            throw .invalidValue(String(
                localized: "\(draft.app.name) has no tvOS version. Only tvOS apps have \(field).", comment: "kind:error · suggest_fields, the Apple TV Privacy Policy"
            ))
        }
        let codes = urls.locales.map(\.locale.code).joined(separator: ", ")
        guard let code = item.locale else {
            throw .unknownLocale(isTVPolicy
                ? String(
                    localized: "The Apple TV Privacy Policy is set per language: pass a locale (\(codes)).",
                    comment: "kind:error · suggest_fields, the Apple TV Privacy Policy"
                )
                : String(localized: "The User Privacy Choices URL is set per language: pass a locale (\(codes))."))
        }
        guard let locale = StoreLocaleCatalog.locale(code: code), urls.remote(locale) != nil else {
            throw .unknownLocale(String(localized: "\(draft.app.name)’s App Privacy has no \(code). Its languages are \(codes)."))
        }
        return isTVPolicy ? .appleTVPolicy(locale) : .privacyChoicesURL(locale)
    }

    /// The tag the item names, as Apple spells it.
    private static func tagSlot(of item: MCPSuggestionItem, in draft: MCPAppInformationDraft) throws(MCPSuggestionRefusal) -> AppInformationSuggestionSlot {
        guard let table = draft.slots.tagsTable else {
            throw .invalidValue(String(localized: "\(draft.app.name)’s tags couldn’t be read.", comment: "kind:other · for the assistant"))
        }
        guard let tag = table.row(named: item.field) else { throw .unknownField(item.field, known: table.tags.map(\.name)) }
        return .appTag(tag.name)
    }
}
