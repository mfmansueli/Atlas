//
//  PageTestSheet.swift
//  Atlas
//

import Foundation

/// The sheets of the page test's page.
enum PageTestSheet: Hashable, Identifiable {
    /// A version being added (nil) or edited.
    case version(UUID?)
    case people
    case submit
    /// Use Version B…, by its ID at Apple.
    case use(String)
    case confirm(PageTestConfirmation)

    var id: Self { self }
}
