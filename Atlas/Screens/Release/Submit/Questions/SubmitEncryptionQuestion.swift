//
//  SubmitEncryptionQuestion.swift
//  Atlas
//

import SwiftUI

/// Apple's encryption question, in plain words. Nothing comes chosen.
struct SubmitEncryptionQuestion: View {
    @Binding var answer: EncryptionAnswer?

    var body: some View {
        VStack(spacing: 0) {
            ForEach(EncryptionAnswer.allCases) { choice in
                if choice != EncryptionAnswer.allCases.first { Divider() }
                SubmitChoiceRow(title: title(choice), detail: detail(choice), isSelected: answer == choice, identifier: "submit.encryption.\(choice.rawValue)") {
                    answer = choice
                }
            }
        }
    }

    private func title(_ choice: EncryptionAnswer) -> String {
        switch choice {
        case .exempt: String(localized: "Only the standard kind", comment: "kind:label · an answer to Apple’s encryption question")
        case .noEncryption: choice.title
        case .other: String(localized: "Another kind", comment: "kind:label · an answer to Apple’s encryption question")
        }
    }

    private func detail(_ choice: EncryptionAnswer) -> String? {
        switch choice {
        case .exempt:
            String(localized: "HTTPS and Apple’s own APIs. No documents needed.", comment: "kind:description · an answer to Apple’s encryption question")
        case .noEncryption: nil
        case .other: String(localized: "Needs documents in App Store Connect.", comment: "kind:description · an answer to Apple’s encryption question")
        }
    }
}
