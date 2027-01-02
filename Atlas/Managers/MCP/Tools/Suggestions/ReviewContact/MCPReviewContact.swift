//
//  MCPReviewContact.swift
//  Atlas
//

import Foundation

/// The App Review contact in tool answers: a person's name, phone and
/// email. Whatever a tool returns goes to the assistant's company, so the
/// contact is left out (whether each field is set stays) unless the
/// assistant asks for it with `include: ["reviewContact"]`.
enum MCPReviewContact {
    static let part = "reviewContact"

    static let fields: [AppInformationSuggestionField] = [.contactFirstName, .contactLastName, .contactPhone, .contactEmail]

    static let property = property(alsoTaking: [:])

    /// `include` with the contact and a tool's `others`, by name with what
    /// each returns.
    static func property(alsoTaking others: [String: String]) -> JSONValue {
        let rest = others.sorted { $0.key < $1.key }
        return [
            "type": "array",
            "items": ["type": "string", "enum": .array(([part] + rest.map(\.key)).map(JSONValue.string))],
            "description": .string("""
            reviewContact: also return the App Review contact's name, phone and email. Leave it out unless the task needs \
            them; without it each field only says whether it's set.
            """ + rest.map { " \($0.key): \($0.value)" }.joined()),
        ]
    }

    /// In place of a value left out.
    static let hiddenNote = "Left out: a person's contact. Ask with include: [\"reviewContact\"] only if the task needs it."

    /// Whether this call asked for the contact; `others` are the other
    /// names the tool takes.
    static func isIncluded(_ arguments: MCPToolArguments, alsoTaking others: [String] = []) throws -> Bool {
        let names = try arguments.optionalStrings("include") ?? []
        let known = [part] + others
        guard names.allSatisfy(known.contains) else {
            throw MCPToolError.invalidArgument(name: "include", expected: others.isEmpty
                ? String(localized: "a list with reviewContact", comment: "kind:other · read by an assistant")
                : String(localized: "a list with \(known.formatted(.list(type: .or)))", comment: "kind:other · read by an assistant"))
        }
        return names.contains(part)
    }

    /// Whether `change` carries the contact: one of its fields, or new
    /// review details, which are created with all of them.
    static func isIn(_ change: PendingChange) -> Bool {
        let builder = AppInformationChangeBuilder(appID: change.appID, ids: AppInformationResourceIDs(appID: change.appID, appInfoID: ""), versionString: nil)
        guard builder.page(of: change) == .appReview, let key = change.id.split(separator: ".").last.map(String.init) else { return false }
        return key == AppInformationChangeBuilder.newReviewDetailKey || AppInformationChangeBuilder.requiredContactFields.contains { $0.rawValue == key }
    }
}
