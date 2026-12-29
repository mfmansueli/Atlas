//
//  OverviewQuestionText.swift
//  Atlas
//

import Foundation

/// Age Rating's questions in plain words (README-DS §19): the question,
/// what it covers with Apple's own name for it, and what each answer means.
struct OverviewQuestionText {
    var appName: String

    func text(_ question: AgeRatingQuestion) -> String {
        switch question {
        case .cartoonViolence:
            String(localized: "Is there cartoon or fantasy violence?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .realisticViolence:
            String(localized: "Is there realistic violence?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .graphicViolence:
            String(localized: "Is there long, cruel or bloody violence?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .sexualContent:
            String(localized: "Is there sexual content or nudity?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .graphicSexualContent:
            String(localized: "Is there explicit sexual content?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .profanity:
            String(localized: "Is there swearing or crude humor?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .horror:
            String(localized: "Is there anything scary?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .matureThemes:
            String(localized: "Are there themes only for grown-ups?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .substances:
            String(localized: "Does it show or mention alcohol, tobacco or drugs?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .weapons:
            String(localized: "Does it show guns or other weapons?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .medical:
            String(localized: "Does it give medical advice?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .wellness:
            String(localized: "Is it about health or wellness?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .messaging:
            String(localized: "Can people write to each other?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .userGeneratedContent:
            String(localized: "Can people see what others post?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .socialMedia:
            String(localized: "Can people scroll a feed of other people’s posts?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .socialMediaAgeRestricted:
            String(localized: "Is the feed off for people under 13?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .datingAndRelationships:
            String(
                localized: "Does \(appName) help people date, or have a romantic AI companion?",
                comment: "kind:title · one of Apple’s questions, in plain words"
            )
        case .sharedLocation:
            String(localized: "Can people share where they are with others?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .advertising:
            String(localized: "Does it show ads?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .webAccess:
            String(localized: "Can people open any website in it?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .parentalControls:
            String(localized: "Can parents limit what children do in it?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .ageAssurance:
            String(localized: "Does it check how old people are?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .simulatedGambling:
            String(localized: "Is there gambling without real money?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .contests:
            String(localized: "Are there contests with prizes?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .lootBoxes:
            String(localized: "Can people buy a surprise?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .gambling:
            String(localized: "Can people bet real money?", comment: "kind:title · one of Apple’s questions, in plain words")
        }
    }

    /// "Live or once, exact or approximate. Apple calls this Shared
    /// Location."
    func explanation(_ question: AgeRatingQuestion) -> String {
        let name = Self.appleName(question)
        let apple = String(localized: "Apple calls this \(name).", comment: "kind:description · one of Apple’s questions, Apple’s own name for it")
        return [covers(question), apple].compactMap(\.self).joined(separator: " ")
    }

    private func covers(_ question: AgeRatingQuestion) -> String? {
        switch question {
        case .cartoonViolence:
            String(
                localized: "Like characters who hit or shoot each other and get up again.",
                comment: "kind:description · one of Apple’s questions, what it covers"
            )
        case .realisticViolence:
            String(localized: "People or animals who get hurt, as in real life.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .graphicViolence:
            String(localized: "Torture, gore or suffering shown in detail.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .sexualContent:
            String(localized: "Suggestive scenes, or people without clothes.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .graphicSexualContent:
            String(localized: "Sex shown in detail.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .profanity:
            String(localized: "In texts, voices or images.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .horror:
            String(localized: "Horror, or scenes made to frighten.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .matureThemes:
            String(localized: "Suggestive or disturbing topics, even without images.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .substances:
            String(localized: "Using them, or talking about them.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .weapons:
            String(localized: "Real or realistic ones.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .medical:
            String(localized: "Diagnoses, treatments or medicines.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .wellness:
            String(localized: "Like sleep, exercise, food or mood.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .messaging:
            String(localized: "Private messages or group chats.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .userGeneratedContent:
            String(localized: "Texts, images, sound or video other people made.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .socialMedia:
            String(
                localized: "Like a social network, with views, likes, comments or shares.",
                comment: "kind:description · one of Apple’s questions, what it covers"
            )
        case .socialMediaAgeRestricted:
            String(
                localized: "Only counts when there’s a feed of other people’s posts.",
                comment: "kind:description · one of Apple’s questions, what it covers"
            )
        case .datingAndRelationships: nil
        case .sharedLocation:
            String(localized: "Live or once, exact or approximate.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .advertising:
            String(localized: "From ad networks, or your own for other products.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .webAccess:
            String(localized: "A browser, or links that lead anywhere on the web.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .parentalControls:
            String(localized: "Settings that block or approve things.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .ageAssurance:
            String(localized: "By asking, by estimating or with an ID.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .simulatedGambling:
            String(localized: "Like slots, poker or betting for points.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .contests:
            String(localized: "Giveaways or competitions people can win.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .lootBoxes:
            String(localized: "Paid boxes, packs or spins whose content is random.", comment: "kind:description · one of Apple’s questions, what it covers")
        case .gambling:
            String(localized: "Casinos, sports bets, lotteries or raffles.", comment: "kind:description · one of Apple’s questions, what it covers")
        }
    }

    /// The name as App Store Connect writes it; it stays in English there.
    static func appleName(_ question: AgeRatingQuestion) -> String {
        switch question {
        case .cartoonViolence: "Cartoon or Fantasy Violence"
        case .realisticViolence: "Realistic Violence"
        case .graphicViolence: "Prolonged Graphic or Sadistic Realistic Violence"
        case .sexualContent: "Sexual Content or Nudity"
        case .graphicSexualContent: "Graphic Sexual Content and Nudity"
        case .profanity: "Profanity or Crude Humor"
        case .horror: "Horror or Fear Themes"
        case .matureThemes: "Mature or Suggestive Themes"
        case .substances: "Alcohol, Tobacco, or Drug Use or References"
        case .weapons: "Guns or Other Weapons"
        case .medical: "Medical or Treatment Information"
        case .wellness: "Health or Wellness Topics"
        case .messaging: "Messaging and Chat"
        case .userGeneratedContent: "User-Generated Content"
        case .socialMedia: "Social Media"
        case .socialMediaAgeRestricted: "Social Media Disabled for Users Under 13"
        case .datingAndRelationships: "Dating and Relationships"
        case .sharedLocation: "Shared Location"
        case .advertising: "Advertising"
        case .webAccess: "Unrestricted Web Access"
        case .parentalControls: "Parental Controls"
        case .ageAssurance: "Age Assurance"
        case .simulatedGambling: "Simulated Gambling"
        case .contests: "Contests"
        case .lootBoxes: "Loot Boxes"
        case .gambling: "Gambling"
        }
    }

    // MARK: - Answers

    func title(_ answer: AgeRatingAnswer) -> String {
        switch answer {
        case .none: String(localized: "No, none", comment: "kind:button · an answer to one of Apple’s questions")
        case .infrequent: String(localized: "A little", comment: "kind:button · an answer to one of Apple’s questions")
        case .frequent: String(localized: "Often", comment: "kind:button · an answer to one of Apple’s questions")
        case .negative, .affirmative: answer.title
        }
    }

    func detail(_ answer: AgeRatingAnswer, to question: AgeRatingQuestion) -> String? {
        switch (question, answer) {
        case (.socialMedia, .affirmative):
            String(localized: "\(appName) has a feed like that", comment: "kind:description · what an answer to Apple means")
        case (.socialMedia, .negative):
            String(localized: "\(appName) has nothing like that", comment: "kind:description · what an answer to Apple means")
        case (.sharedLocation, .affirmative):
            String(localized: "Others can see a person’s location", comment: "kind:description · what an answer to Apple means")
        case (.sharedLocation, .negative):
            String(localized: "\(appName) never shows it to anyone else", comment: "kind:description · what an answer to Apple means")
        case (.datingAndRelationships, .affirmative):
            String(localized: "Dating, or a romantic or sexual companion", comment: "kind:description · what an answer to Apple means")
        case (.datingAndRelationships, .negative):
            String(localized: "Neither of these", comment: "kind:description · what an answer to Apple means")
        case (_, .none):
            String(localized: "Apple calls this None", comment: "kind:description · what an answer to Apple means")
        case (_, .infrequent):
            String(localized: "Now and then. Apple calls this Infrequent", comment: "kind:description · what an answer to Apple means")
        case (_, .frequent):
            String(localized: "A big part of it. Apple calls this Frequent", comment: "kind:description · what an answer to Apple means")
        case (_, .affirmative), (_, .negative):
            nil
        }
    }
}
