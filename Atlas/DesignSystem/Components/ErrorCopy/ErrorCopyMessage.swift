//
//  ErrorCopyMessage.swift
//  Atlas
//

import SwiftUI

/// An Apple error as the error template shows it: what happened and what
/// to do, in the error tint, with a "Details" button that shows Apple's
/// own text in a popover, and Fix a Problem, which opens Help at the
/// heading for this kind of error. Apple's text is never the message.
struct ErrorCopyMessage: View {
    let copy: AppleErrorCopy
    @State private var showsDetails = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            InlineMessage.error(copy.summary)
            if let details = copy.details {
                ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
                    .font(.callout)
            }
            if let topic = copy.fixTopic {
                FixProblemLink(topic: topic)
            }
        }
    }
}

#Preview {
    ErrorCopyMessage(copy: AppleErrorCopy(
        "Prices didn’t load.",
        error: AppStoreConnectError.server(statusCode: 503, detail: nil)
    ))
    .padding()
}
