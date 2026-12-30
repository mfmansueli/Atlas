//
//  NominationTextField.swift
//  Atlas
//

import SwiftUI

/// A nomination's text (name, description or notes) with its count against
/// Apple's limit: "42 of 60 characters", red once it's over. A refused
/// description is outlined in amber.
struct NominationTextField: View {
    let placeholder: String
    /// The nomination's text it is, for Apple's limit.
    let field: NominationField
    @Binding var text: String
    var isRequired = false
    var isMultiline = false
    var isFlagged = false
    var identifier: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Group {
                if isMultiline {
                    TextField(placeholder, text: $text, axis: .vertical)
                        .lineLimit(4...10)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .textFieldStyle(.plain)
            .padding(Spacing.small)
            .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                    .strokeBorder(isOver ? Palette.err : isFlagged ? Palette.warn : Palette.separator, lineWidth: isOver || isFlagged ? 1 : 0.5)
            }
            .accessibilityIdentifier(identifier)
            Text(Self.count(text, field: field, isRequired: isRequired))
                .font(.subheadline)
                .foregroundStyle(isOver ? Palette.err : Palette.label2)
                .accessibilityIdentifier("\(identifier).count")
        }
    }

    private var isOver: Bool {
        field.limit?.isExceeded(by: Self.trimmed(text)) ?? false
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// "Required · up to 60 characters" while empty, else "12 of 60
    /// characters".
    static func count(_ text: String, field: NominationField, isRequired: Bool) -> String {
        guard let limit = field.limit else { return "" }
        let count = limit.count(trimmed(text))
        let maximum = limit.maximum.formatted()
        if count == 0 {
            return isRequired
                ? String(localized: "Required · up to \(maximum) characters", comment: "kind:hint · under a nomination’s empty field")
                : String(localized: "Up to \(maximum) characters", comment: "kind:hint · under a nomination’s empty field")
        }
        return String(localized: "\(count.formatted()) of \(maximum) characters", comment: "kind:hint · under a nomination’s field")
    }
}
