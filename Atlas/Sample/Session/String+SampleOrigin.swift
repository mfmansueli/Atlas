//
//  String+SampleOrigin.swift
//  Atlas
//

import Foundation

/// An assistant's name inside a sentence. The sample's suggestions are
/// tagged "Sample", which only reads well as a tag.
extension String {
    /// Opening a sentence: "The sample suggests…".
    var asSubject: String {
        if SampleStage.isOrigin(self) { return String(localized: "The sample", comment: "kind:other · who suggested it, opening a sentence") }
        if self == SampleText.yourAssistant { return prefix(1).uppercased() + dropFirst() }
        return self
    }

    /// Inside one: "Suggested by the sample".
    var inSentence: String {
        SampleStage.isOrigin(self) ? String(localized: "the sample", comment: "kind:other · who suggested it, inside a sentence") : self
    }
}
