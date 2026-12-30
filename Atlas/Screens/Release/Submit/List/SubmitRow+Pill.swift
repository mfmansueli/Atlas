//
//  SubmitRow+Pill.swift
//  Atlas
//

import Foundation

extension SubmitRow.TagStyle {
    var pill: PillStyle {
        switch self {
        case .neutral: .neutral
        case .withApple: .accent
        case .rejected: .danger
        }
    }
}
