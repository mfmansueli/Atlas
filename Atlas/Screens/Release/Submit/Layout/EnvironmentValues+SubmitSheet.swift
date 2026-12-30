//
//  EnvironmentValues+SubmitSheet.swift
//  Atlas
//

import SwiftUI

extension EnvironmentValues {
    /// How tall the Submit sheet can be in this window.
    @Entry var submitSheetMaxHeight: CGFloat = Metrics.minimumWindowHeight - Metrics.submitSheetWindowMargin
}
