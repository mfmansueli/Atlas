//
//  EnvironmentValues+AppleWait.swift
//  Atlas
//

import SwiftUI

extension EnvironmentValues {
    /// Why the page's answer takes longer, for its skeleton's VoiceOver
    /// label; nil while nothing waits.
    @Entry var appleWaitSentence: String?
}
