//
//  CheckWordsButton.swift
//  Atlas
//

import SwiftUI

/// "Check Words…" beside the next version's Keywords field: opens the page
/// with what Apple shows for each word.
struct CheckWordsButton: View {
    let viewModel: StorePageViewModel
    let locale: StoreLocale

    var body: some View {
        Button {
            viewModel.openWords(WordsPlace(locale: locale))
        } label: {
            Text("Check Words…", comment: "kind:button · Store Page, beside the Keywords field")
        }
        .controlSize(.small)
        .fixedSize()
        .help(String(localized: "What Apple shows for each word", comment: "kind:tooltip · Store Page, Check Words"))
        .accessibilityIdentifier("storePage.checkWords")
    }
}
