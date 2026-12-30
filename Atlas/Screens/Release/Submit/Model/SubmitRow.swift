//
//  SubmitRow.swift
//  Atlas
//

import Foundation

/// One row of the Submit sheet's list: a checkbox or a symbol, the name
/// with its pill, a line or two, and at most one button.
struct SubmitRow: Identifiable, Hashable, Sendable {
    enum Lead: Hashable, Sendable {
        case checkbox(isOn: Bool, isEnabled: Bool)
        case symbol(String)
        /// How the version is released stands by itself.
        case none
    }

    enum Tone: Hashable, Sendable {
        case plain
        /// It needs the person.
        case warning
        case rejected
    }

    struct Line: Hashable, Sendable {
        var text: String
        var tone: Tone = .plain
    }

    enum TagStyle: Hashable, Sendable {
        /// What kind of thing it is: never coloured.
        case neutral
        /// Where it is with Apple.
        case withApple
        case rejected
    }

    struct Tag: Hashable, Sendable {
        var text: String
        var style = TagStyle.neutral
    }

    struct Button: Hashable, Sendable {
        var title: String
        var action: SubmitAction
        /// Blue text instead of a tinted button.
        var isLink = false
    }

    var id: String
    var lead: Lead
    var title: String
    /// What kind of thing it is: "New texts".
    var tag: Tag?
    /// Where it is with Apple: "In review".
    var state: Tag?
    var lines: [Line] = []
    var button: Button?

    var isOn: Bool {
        if case .checkbox(true, _) = lead { return true }
        return false
    }

    /// "Lumen Plus Monthly, new texts, selected. Name and description in 3
    /// languages. The price stays."
    var accessibilityText: String {
        var name = [title]
        name += [tag, state].compactMap { $0?.text.lowercased() }
        if case let .checkbox(isOn, isEnabled) = lead {
            name.append(isOn
                ? String(localized: "selected", comment: "kind:accessibility-label · a row of the Submit sheet")
                : isEnabled
                ? String(localized: "not selected", comment: "kind:accessibility-label · a row of the Submit sheet")
                : String(localized: "can’t be selected", comment: "kind:accessibility-label · a row of the Submit sheet"))
        }
        // A list of facts has no period of its own: the next line would run on.
        let lines = lines.map(\.text).filter { !$0.isEmpty }
            .reduce(into: "") { text, line in text += text.isEmpty ? line : text.hasSuffix(".") ? " \(line)" : ". \(line)" }
        return lines.isEmpty ? name.joined(separator: ", ") : "\(name.joined(separator: ", ")). \(lines)"
    }
}
