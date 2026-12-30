//
//  SentVersionPage.swift
//  Atlas
//

import Foundation

/// The pages that go to App Review with the app's version and say so in a
/// bar while Apple has it. The Store Page has its own.
enum SentVersionPage: Hashable, Sendable {
    case screenshots
    /// App Information's General page.
    case general
}
