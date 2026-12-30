//
//  ChoiceRowButtonStyle.swift
//  Atlas
//

import SwiftUI

/// A choice's row as a button. A plain button fades everything in it when
/// it can't be chosen, also the line saying why; here the row picks its own
/// colors, so the reason stays readable.
struct ChoiceRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}
