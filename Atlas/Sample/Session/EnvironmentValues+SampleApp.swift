//
//  EnvironmentValues+SampleApp.swift
//  Atlas
//

import SwiftUI

extension EnvironmentValues {
    /// The window shows the Sample App (README-DS §29): its marks and words
    /// say so. DEBUG scenes use the same made-up app and leave it off.
    @Entry var isSampleApp = false
}
