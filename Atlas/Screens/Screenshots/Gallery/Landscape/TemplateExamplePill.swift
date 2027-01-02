//
//  TemplateExamplePill.swift
//  Atlas
//

import SwiftUI

/// "Example": the window is drawn, because the app has no captures yet.
struct TemplateExamplePill: View {
    var body: some View {
        Pill(text: String(localized: "Example", comment: "kind:pill · a drawn window, before the app has captures"), style: .neutral)
    }
}
