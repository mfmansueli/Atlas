//
//  SubmitRowButtonStyle.swift
//  Atlas
//

import SwiftUI

/// A row of the Submit sheet that's one button. A locked one keeps its
/// colours, unlike `.plain`: its line says why it's locked.
struct SubmitRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
