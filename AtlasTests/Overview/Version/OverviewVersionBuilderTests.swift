//
//  OverviewVersionBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the version card's title is the one thing to do, its
/// sentence what that means, with one filled button at most.
@Suite("Overview · version card")
struct OverviewVersionBuilderTests {
    private typealias Support = OverviewTestSupport

    private func primaries(_ content: OverviewVersionContent) -> [OverviewVersionButton] {
        content.buttons.filter(\.isPrimary)
    }

    // MARK: - Before submitting

    @Test func fourQuestionsAreTheOneThingToDo() {
        let content = Support.content {
            $0.blockers = Support.questionBlockers
            $0.questions = Support.questions
            $0.risks = [Support.whatsNewRisk(), Support.privacyLinkRisk()]
        }
        #expect(content.title == "Answer 4 questions to submit 1.2.2")
        #expect(content.sentence == "Until Apple approves it, people keep getting 1.2.1.")
        #expect(content.buttons.map(\.title) == ["Answer 4 Questions…"])
        #expect(primaries(content).map(\.action) == [.answerQuestions])
        #expect(content.groups.map(\.title) == ["Apple needs this", "Apple may reject 1.2.2 for this"])
        #expect(content.groups[0].rows.map(\.title) == ["Age Rating", "App Compliance"])
        #expect(content.groups[0].rows.map(\.line) == ["3 questions, new from Apple this fall", "1 question"])
        #expect(content.steps.map(\.state) == [.current, .upcoming, .upcoming])
    }

    @Test func afterTwoAnswersItSaysHowManyAreLeft() {
        let questions = Support.questions
        let content = Support.content {
            $0.blockers = Support.questionBlockers
            $0.questions = questions
            $0.answers = [questions[0].id: "negative", questions[1].id: "negative"]
        }
        #expect(content.title == "Answer 2 more questions to submit 1.2.2")
        #expect(content.buttons.map(\.title) == ["Continue…"])
        #expect(content.groups.first?.rows.first?.line == "2 of 3 questions answered")
    }

    @Test func everyAnswerGivenAsksToSaveThem() {
        let questions = Support.questions
        let content = Support.content {
            $0.blockers = Support.questionBlockers
            $0.questions = questions
            $0.answers = Dictionary(uniqueKeysWithValues: questions.map { ($0.id, $0.choices[1].id) })
        }
        #expect(content.title == "Save your answers to submit 1.2.2")
        #expect(primaries(content).map(\.title) == ["Check Answers…"])
        #expect(content.groups.first?.rows.allSatisfy { $0.tone == .ok && $0.isStatic } == true)
    }

    @Test func onlyRisksLeaveSubmitAnywayWithoutAFilledButton() {
        let content = Support.content { $0.risks = [Support.whatsNewRisk(), Support.privacyLinkRisk()] }
        #expect(content.title == "Fix 2 things before you submit 1.2.2")
        #expect(content.sentence == "You can submit now, but Apple may reject it.")
        #expect(content.buttons.map(\.title) == ["Submit Anyway…"])
        #expect(primaries(content).isEmpty)
    }

    @Test func nothingLeftIsReadyToSubmit() {
        let content = Support.content()
        #expect(content.title == "1.2.2 is ready to submit")
        #expect(primaries(content).map(\.action) == [.submit(.version)])
        #expect(content.groups.isEmpty)
        #expect(content.steps.map(\.state) == [.done, .upcoming, .upcoming])
    }

    @Test func aBuildThatArrivedWithAFixIsNamed() {
        let content = Support.content { $0.arrivedBuild = .init(number: "45", uploaded: nil, summary: "It shows the free week to new people.") }
        #expect(content.sentence == "Build 45 arrived. It shows the free week to new people.")
    }

    @Test func withoutABuildXcodeComesFirst() {
        let content = Support.content {
            $0.blockers = [.build(isOneReady: false)] + Support.questionBlockers
            $0.questions = Support.questions
        }
        #expect(content.title == "Upload a build to start 1.2.2")
        #expect(primaries(content).map(\.action) == [.openXcode])
        #expect(content.groups.flatMap(\.rows).map(\.id) == ["ageRating", "appCompliance"], "the build is the title, not a row")
    }

    @Test func oneOtherThingIsNamedInTheTitle() {
        let content = Support.content { $0.blockers = [.whatsNew(missing: [.italian])] }
        #expect(content.title == "Add What’s New in Italian to submit 1.2.2")
        #expect(primaries(content).map(\.action) == [.open(.section(.storePage, .showLanguage("it")))])
        #expect(content.groups.first?.rows.first?.line == "Italian has none")
    }

    @Test func severalThingsAreCountedAndTheQuestionsLead() {
        let content = Support.content {
            $0.blockers = Support.questionBlockers + [.encryption, .reviewInformation]
            $0.questions = Support.questions
        }
        #expect(content.title == "3 things left before you submit 1.2.2")
        #expect(primaries(content).map(\.action) == [.answerQuestions])
    }

    @Test func aFirstVersionHasNothingToKeepGetting() {
        let content = Support.content {
            $0.liveVersion = nil
            $0.blockers = [.encryption]
        }
        #expect(content.sentence == "People get it once Apple approves it.")
    }

    // MARK: - App Compliance answers App Information asks for

    @Test func anAnswerForOneCountryDoesntHoldTheVersion() {
        let content = Support.content { $0.blockers = [.appCompliance(toAnswer: 2, toEnter: 0)] }
        #expect(content.title == "1.2.2 is ready to submit")
        #expect(content.groups.map(\.title) == ["To sell in every country"])
        #expect(content.groups.first?.rows.first?.line == "2 answers to give in App Information")
    }

    @Test func answersToCopyAreOnApplesWebsite() {
        let content = Support.content { $0.blockers = [.appCompliance(toAnswer: 0, toEnter: 1)] }
        #expect(content.groups.map(\.title) == ["Enter this on Apple’s website"])
        #expect(content.groups.first?.rows.first?.line == "1 answer is ready to copy")
    }

    /// The trader status is saved here, and only Apple's website takes it:
    /// the card says so beside what some countries still ask.
    @Test func anAnswerToEnterShowsBesideTheOnesToGive() {
        let content = Support.content { $0.blockers = [.appCompliance(toAnswer: 2, toEnter: 1)] }
        #expect(content.title == "1.2.2 is ready to submit")
        #expect(content.groups.map(\.title) == ["To sell in every country", "Enter this on Apple’s website"])
        #expect(Set(content.groups.flatMap(\.rows).map(\.id)).count == 2)

        // While its question is still open, that row speaks for it.
        let asking = Support.content {
            $0.blockers = Support.questionBlockers.dropLast() + [.appCompliance(toAnswer: 1, toEnter: 1, asked: 1)]
            $0.questions = Support.questions
        }
        #expect(asking.groups.map(\.id) == ["needs"])
    }

    // MARK: - Risks

    @Test func whatWasFixedStaysBesideWhatsLeft() {
        let done = OverviewRowContent.done(id: "risk.a", title: "Fixed", line: nil)
        let content = Support.content {
            $0.risks = [Support.privacyLinkRisk()]
            $0.fixed = [done]
        }
        #expect(content.title == "Fix 1 thing before you submit 1.2.2")
        #expect(content.groups.first?.rows.map(\.tone) == [.neutral, .ok])
        #expect(content.groups.first?.shownCount == OverviewVersionBuilder.usualRiskCount)
    }

    // MARK: - Rows

    @Test func rowsNeverPutOffWhatAppleNeeds() {
        let content = Support.content {
            $0.blockers = Support.questionBlockers
            $0.questions = Support.questions
        }
        let details = content.groups.flatMap(\.rows).compactMap(\.detail)
        #expect(details.count == 2)
        #expect(details.allSatisfy { !$0.canPutOff && $0.action == .answerQuestions })
        #expect(details.first?.why == "Apple added 3 questions this fall and won’t accept an update without them.")
    }

    @Test func everyBlockerHasARowATitleAndAPlace() {
        let blockers: [SubmissionBlocker] = [
            .build(isOneReady: true), .whatsNew(missing: [.italian, .german]), .encryption, .reviewInformation,
            .screenshots(primary: .englishUS, displayType: .iPhone), .screenshots(primary: .englishUS, displayType: .mac),
        ]
        for blocker in blockers {
            let row = OverviewVersionBuilder.row(blocker)
            #expect(row.action == .destination(blocker.destination))
            #expect(row.tone == .warn)
            #expect(row.line?.isEmpty == false)
            #expect(OverviewVersionBuilder.title(for: blocker, version: "1.2.2").contains("1.2.2"))
            #expect(OverviewVersionBuilder.button(for: blocker).isPrimary)
        }
    }

    // MARK: - VoiceOver

    @Test func stepsReadTheirPlaceAndState() {
        #expect(OverviewVersionStep.steps(.inReview).map(\.accessibilityText) == [
            "Step 1, Get it ready, done", "Step 2, Apple reviews it, now", "Step 3, On the App Store, later",
        ])
        #expect(OverviewVersionStep.steps(.rejected)[1].accessibilityText == "Step 2, Apple rejected it, needs a fix")
    }
}
