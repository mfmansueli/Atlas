//
//  DevicePageTexts.swift
//  Atlas
//

import Foundation

/// The texts the page Preview draws shows in one language.
struct DevicePageTexts: Hashable, Sendable {
    var name = ""
    var subtitle = ""
    var description = ""

    /// The fields the page shows, in its order.
    static let fields: [ListingField] = [.name, .subtitle, .description]

    init(name: String = "", subtitle: String = "", description: String = "") {
        self.name = name
        self.subtitle = subtitle
        self.description = description
    }

    /// `locale`'s texts as App Store Connect has them; a language without a
    /// field of its own shows the primary language's, as the App Store does.
    init(content: StorePageContent?, locale: StoreLocale, appName: String) {
        func text(_ field: ListingField) -> String {
            for code in [locale, content?.primaryLocale].compactMap(\.self) {
                if let value = content?.texts[code]?[field], !value.isEmpty { return value }
            }
            return ""
        }
        name = text(.name).isEmpty ? appName : text(.name)
        subtitle = text(.subtitle)
        description = text(.description)
    }

    subscript(field: ListingField) -> String {
        switch field {
        case .name: name
        case .subtitle: subtitle
        case .description: description
        default: ""
        }
    }

    /// These texts with the ones that wait in Review & Push on top.
    func applying(_ waiting: [ListingField: String]) -> DevicePageTexts {
        DevicePageTexts(
            name: waiting[.name] ?? name, subtitle: waiting[.subtitle] ?? subtitle, description: waiting[.description] ?? description
        )
    }
}
