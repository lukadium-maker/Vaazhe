import Foundation
import SwiftData
import XCTest
@testable import Elphy

final class ReadingTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar = Calendar(identifier: .gregorian)

    private var contentBundle: Bundle {
        #if SWIFT_PACKAGE
        Bundle.module
        #else
        Bundle.main
        #endif
    }

    private func load() throws -> (stories: [ReadingStory], cards: [Card]) {
        let cards = try Card.load(from: contentBundle)
        return (try ReadingContent.load(cards: cards, from: contentBundle), cards)
    }

    func testApprovedStoryCoversAreMappedByStableIDWithFallbackForOtherStories() throws {
        let (stories, _) = try load()
        let expected = [
            "elfy-reading-01": "story_elfy-reading-01_cover",
            "elfy-reading-02": "story_elfy-reading-02_cover",
            "elfy-reading-03": "story_elfy-reading-03_cover",
            "elfy-reading-04": "story_elfy-reading-04_cover",
            "elfy-reading-05": "story_elfy-reading-05_cover",
            "elfy-reading-06": "story_elfy-reading-06_cover",
            "elfy-reading-07": "story_elfy-reading-07_cover",
            "elfy-reading-08": "story_elfy-reading-08_cover",
            "elfy-reading-09": "story_elfy-reading-09_cover",
            "elfy-reading-10": "story_elfy-reading-10_cover",
            "elfy-reading-11": "story_elfy-reading-11_cover",
            "elfy-reading-12": "story_elfy-reading-12_cover",
            "elfy-reading-13": "story_elfy-reading-13_cover",
            "elfy-reading-14": "story_elfy-reading-14_cover",
            "elfy-reading-15": "story_elfy-reading-15_cover",
            "elfy-reading-16": "story_elfy-reading-16_cover",
            "elfy-reading-17": "story_elfy-reading-17_cover",
            "elfy-reading-18": "story_elfy-reading-18_cover",
            "elfy-reading-19": "story_elfy-reading-19_cover",
            "elfy-reading-20": "story_elfy-reading-20_cover",
            "elfy-reading-21": "story_elfy-reading-21_cover",
            "elfy-reading-22": "story_elfy-reading-22_cover",
            "elfy-reading-23": "story_elfy-reading-23_cover",
            "elfy-reading-24": "story_elfy-reading-24_cover",
            "elfy-reading-25": "story_elfy-reading-25_cover",
            "elfy-reading-26": "story_elfy-reading-26_cover",
            "elfy-reading-27": "story_elfy-reading-27_cover",
            "elfy-reading-28": "story_elfy-reading-28_cover",
            "elfy-reading-29": "story_elfy-reading-29_cover",
            "elfy-reading-30": "story_elfy-reading-30_cover",
            "elfy-reading-31": "story_elfy-reading-31_cover",
            "elfy-reading-32": "story_elfy-reading-32_cover",
            "elfy-reading-33": "story_elfy-reading-33_cover",
            "elfy-reading-34": "story_elfy-reading-34_cover",
            "elfy-reading-35": "story_elfy-reading-35_cover",
            "elfy-reading-36": "story_elfy-reading-36_cover",
            "elfy-reading-37": "story_elfy-reading-37_cover",
            "elfy-reading-38": "story_elfy-reading-38_cover",
            "elfy-reading-39": "story_elfy-reading-39_cover",
            "elfy-reading-40": "story_elfy-reading-40_cover",
            "elfy-reading-41": "story_elfy-reading-41_cover",
            "elfy-reading-42": "story_elfy-reading-42_cover"
        ]
        XCTAssertTrue(Set(expected.keys).isSubset(of: Set(stories.map(\.id))))
        for story in stories.reversed() {
            XCTAssertEqual(ReadingCover.assetName(for: story.id), expected[story.id])
        }
        XCTAssertNil(ReadingCover.assetName(for: "future-story"))
    }

    func testBundledStoriesValidateWithVocabularyOffline() throws {
        let (stories, cards) = try load()
        let cardIDs = Set(cards.map(\.id))
        XCTAssertEqual(stories.count, 42)
        XCTAssertEqual(Set(stories.map(\.id)).count, 42)
        XCTAssertEqual(stories.flatMap(\.questions).count, 126)
        let targetIDs = Set(stories.flatMap(\.targetWordIds))
        XCTAssertEqual(targetIDs.count, 236)
        XCTAssertTrue(targetIDs.isSubset(of: cardIDs))
        for story in stories {
            XCTAssertEqual(story.questions.count, 3)
            XCTAssertGreaterThan(story.readingMinutes, 0)
            for question in story.questions {
                XCTAssertEqual(question.optionsEn.count, 4)
                XCTAssertTrue(question.optionsEn.indices.contains(question.correctIndex))
                XCTAssertFalse(question.explanationFa.isEmpty)
            }
        }
    }

    func testNewStoriesLinkEveryTarget() throws {
        let (stories, _) = try load()
        let added = Array(stories.dropFirst(20))
        for story in added {
            XCTAssertEqual(Set(ReadingVocabulary.matches(in: story).map(\.id)), Set(story.targetWordIds))
        }
    }

    func testAllStoriesBundlePersianTranslations() throws {
        let (stories, _) = try load()
        let translated = stories.filter { $0.textFa?.isEmpty == false }
        XCTAssertEqual(translated.count, 42)
        XCTAssertEqual(Set(translated.map(\.level)), Set(ReadingLevel.allCases))
        XCTAssertTrue(translated.allSatisfy { $0.textFa?.contains("ي") == false })
    }

    @MainActor func testReadingResetClearsCompletionAndAllowsFreshDailyPick() throws {
        let (stories, _) = try load()
        let original = stories[0]
        let replacement = stories[1]
        let ids = Set(stories.map(\.id))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("reading.store")
        do {
            let container = try ReadingStore.makeContainer(at: url)
            let context = container.mainContext
            _ = try ReadingStore.dailyStoryID(at: now, calendar: calendar, availableIDs: ids,
                                             in: context) { _ in original.id }
            try ReadingStore.complete(original, score: 3, at: now, in: context)
            XCTAssertEqual(try ReadingStore.records(in: context)[original.id]?.completed, true)
            try ReadingStore.reset(in: context)
        }
        let container = try ReadingStore.makeContainer(at: url)
        let context = container.mainContext
        XCTAssertTrue(try ReadingStore.records(in: context).isEmpty)
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: now, calendar: calendar, availableIDs: ids,
                                                    in: context) { _ in replacement.id }, replacement.id)
    }

    func testStoryCardActionsForUnreadInProgressAndCompletedStories() {
        XCTAssertEqual(ReadingCardAction(record: nil, hasReadingPosition: false), .start)
        XCTAssertEqual(ReadingCardAction(record: nil, hasReadingPosition: true), .resume)
        let read = ReadingRecord(read: true, bestScore: 0, recentScore: nil, attempts: 0, lastCompletion: nil)
        XCTAssertEqual(ReadingCardAction(record: read, hasReadingPosition: false), .resume)
        let completed = ReadingRecord(read: true, bestScore: 0, recentScore: 0, attempts: 1, lastCompletion: now)
        XCTAssertEqual(ReadingCardAction(record: completed, hasReadingPosition: true), .reread)
    }

    func testLevelAndReadFilters() throws {
        let (stories, _) = try load()
        for (filter, count) in [(ReadingFilter.all, 42), (.a1, 7), (.a2, 30), (.b1, 5), (.read, 0)] {
            XCTAssertEqual(stories.filter { filter.includes($0, record: nil) }.count, count)
        }
        let read = ReadingRecord(read: true, bestScore: 0, recentScore: nil, attempts: 0, lastCompletion: nil)
        let story = try XCTUnwrap(stories.first)
        XCTAssertTrue(ReadingFilter.read.includes(story, record: read))
        XCTAssertFalse(read.completed)
    }

    func testRejectsBrokenReferencesQuestionsAndTargetOccurrences() throws {
        let (_, cards) = try load()
        let url = try XCTUnwrap(contentBundle.url(forResource: "elfy-reading-stories-20", withExtension: "json"))
        let source = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let original = try XCTUnwrap(source["stories"] as? [[String: Any]])
        for (field, replacement) in [
            ("targetWordIds", ["unknown"]),
            ("textEn", "No target appears here."),
            ("questions", [["id": "q1", "promptEn": "Which?", "optionsEn": ["A", "B", "C", "D"],
                            "correctIndex": 4, "explanationFa": "توضیح"]])
        ] as [(String, Any)] {
            var document = source
            var stories = original
            stories[0][field] = replacement
            document["stories"] = stories
            let corrupted = try JSONSerialization.data(withJSONObject: document)
            XCTAssertThrowsError(try ReadingContent.decode(corrupted, cards: cards), field)
        }
    }

    func testEnglishTokenRangesKeepPunctuationAndPersianContentIntact() throws {
        let (stories, _) = try load()
        let train = try XCTUnwrap(stories.first)
        let matches = ReadingVocabulary.matches(in: train)
        XCTAssertTrue(matches.contains { train.textEn[$0.range] == "leaves" && $0.id == "en-leave-verb" })
        XCTAssertTrue(matches.contains { train.textEn[$0.range] == "arrives" && $0.id == "en-arrive-verb" })
        XCTAssertTrue(ReadingVocabulary.forms(for: "bring").contains("brought"))
        let text = "پاسخ: “arrived,” Hamed’s quick snack in traffic."
        XCTAssertEqual(ReadingVocabulary.tokens(in: text).map { String(text[$0]) },
                       ["arrived", "Hamed’s", "quick", "snack", "in", "traffic"])
        XCTAssertEqual(train.titleFa, "قطار صبح زود")
        let cafe = try XCTUnwrap(stories.first { $0.id == "elfy-reading-07" })
        XCTAssertFalse(ReadingVocabulary.matches(in: cafe).contains { $0.id == "en-taste-verb" })
    }

    func testNewLearnerGetsBeginnerStoryAndRecentCompletionRotatesFallback() throws {
        let (stories, _) = try load()
        let first = try XCTUnwrap(ReadingRecommendationEngine.recommend(
            stories: stories, statuses: [:], progress: [:], recalls: [], records: [:], at: now
        ))
        XCTAssertEqual(first.storyID, "elfy-reading-01")
        XCTAssertTrue(first.matchingVocabularyIDs.isEmpty)
        let completed = ReadingRecord(read: true, bestScore: 3, recentScore: 3, attempts: 1, lastCompletion: now)
        let next = try XCTUnwrap(ReadingRecommendationEngine.recommend(
            stories: stories, statuses: [:], progress: [:], recalls: [], records: [first.storyID: completed], at: now
        ))
        XCTAssertEqual(next.storyID, "elfy-reading-02")
    }

    func testFirstVocabularyLessonPreparesLearnerForTheEarlyTrain() throws {
        let (stories, cards) = try load()
        let planner = StudyPlanner(cards: cards, progress: [:], goal: 10, at: now, calendar: calendar)
        let firstStory = try XCTUnwrap(ReadingRecommendationEngine.recommend(
            stories: stories, statuses: planner.status, progress: [:], recalls: [], records: [:], at: now,
            calendar: calendar
        ))
        let story = try XCTUnwrap(stories.first { $0.id == firstStory.storyID })
        XCTAssertEqual(story.titleEn, "The Early Train")
        XCTAssertEqual(planner.newCards.count, 10)
        XCTAssertTrue(Set(story.targetWordIds).isSubset(of: Set(planner.newCards.map(\.id))))
        XCTAssertEqual(Set(planner.newCards.map(\.word)).subtracting(story.targetWords), ["train", "morning", "late"])
    }

    func testDayOneStorySeparatesTodaysLessonFromPreviouslyStudiedWords() throws {
        let (stories, cards) = try load()
        let train = try XCTUnwrap(stories.first)
        let index = ReadingPassageIndex(stories: stories, cards: cards)
        let lesson = StudyPlanner(cards: cards, progress: [:], goal: 10, at: now, calendar: calendar).newCards
        let ids = Set(lesson.map(\.id))
        let progress = Dictionary(uniqueKeysWithValues: lesson.map {
            ($0.id, StudyPlanner.Progress(introduced: now, due: now))
        })
        let before = index.familiarity(for: train, encountered: [], introducedToday: ids)
        XCTAssertTrue(before.todayPassageIDs.isEmpty)
        XCTAssertTrue(ids.allSatisfy { before.highlight(for: $0) == nil })

        let tomorrow = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: now))
        for (date, expectedToday) in [(now, ids), (tomorrow, Set<String>())] {
            let planner = StudyPlanner(cards: cards, progress: progress, goal: 10, at: date, calendar: calendar)
            let familiarity = index.familiarity(for: train, encountered: ids,
                introducedToday: Set(planner.cardsIntroducedToday.map(\.id)))
            XCTAssertEqual(familiarity.todayPassageIDs, expectedToday)
            XCTAssertEqual(familiarity.previouslyStudiedPassageIDs, ids.subtracting(expectedToday))
            for id in ids {
                XCTAssertEqual(familiarity.highlight(for: id), expectedToday.contains(id) ? .today : .familiar)
            }
        }
        XCTAssertEqual(Set(lesson.map(\.word)),
                       ["train", "ticket", "station", "wait", "arrive", "early", "leave", "meet", "morning", "late"])
    }

    func testSecondVocabularyLessonPreparesLearnerForATripWithAProblem() throws {
        let (stories, cards) = try load()
        let first = StudyPlanner(cards: cards, progress: [:], goal: 10, at: now, calendar: calendar)
        let nextDay = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: now))
        var progress = Dictionary(uniqueKeysWithValues: first.newCards.map {
            ($0.id, StudyPlanner.Progress(introduced: now, due: nextDay))
        })
        let second = StudyPlanner(cards: cards, progress: progress, goal: 10, at: nextDay, calendar: calendar)
        XCTAssertEqual(second.newCards.count, 10)
        for card in second.newCards {
            progress[card.id] = .init(introduced: nextDay, due: nextDay)
        }
        let story = try XCTUnwrap(stories.first { $0.titleEn == "A Trip with a Problem" })
        XCTAssertTrue(Set(story.targetWordIds).isSubset(of: Set(progress.keys)))
        let completed = ReadingRecord(read: true, bestScore: 3, recentScore: 3, attempts: 1, lastCompletion: now)
        let recommendation = ReadingRecommendationEngine.recommend(
            stories: stories, statuses: second.status, progress: progress, recalls: [],
            records: ["elfy-reading-01": completed], at: nextDay, calendar: calendar,
            previousStoryID: "elfy-reading-01"
        )
        XCTAssertEqual(recommendation?.storyID, story.id)
    }

    @MainActor func testDayFourStoryUsesLessonWordsAndProtectsOpenedAssignment() throws {
        let (stories, cards) = try load()
        let breakfast = try XCTUnwrap(stories.first { $0.titleEn == "Breakfast for Two" })
        let train = try XCTUnwrap(stories.first)
        let candidates = [train, breakfast]
        let index = ReadingPassageIndex(stories: stories, cards: cards)
        var progress: [String: StudyPlanner.Progress] = [:]
        let date = try XCTUnwrap(calendar.date(byAdding: .day, value: 3, to: now))
        for offset in 0..<3 {
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: now))
            let planner = StudyPlanner(cards: cards, progress: progress, goal: 10, at: day, calendar: calendar)
            for card in try XCTUnwrap(planner.dailyPlan).cards {
                let old = progress[card.id]
                let next = Schedule(days: old?.days ?? 0, streak: old?.streak ?? 0, due: old?.due ?? day)
                    .rated(.good, at: day, calendar: calendar)
                progress[card.id] = .init(introduced: old?.introduced ?? day, due: next.due,
                                          days: next.days, streak: next.streak)
            }
        }
        let before = StudyPlanner(cards: cards, progress: progress, goal: 10, at: date, calendar: calendar)
        let lessonIDs = Set(before.newCards.map(\.id))
        let reinforced = index.familiarity(for: breakfast, encountered: lessonIDs).familiarPassageIDs
        XCTAssertEqual(Set(cards.filter { reinforced.contains($0.id) }.map(\.word)),
                       ["already", "borrow", "open", "agree"])
        XCTAssertEqual(ReadingRecommendationEngine.recommend(stories: candidates, statuses: before.status,
            progress: progress, recalls: [], records: [:], at: date, calendar: calendar, passageIndex: index,
            lessonIDs: lessonIDs)?.storyID, breakfast.id)

        for id in reinforced { progress[id] = .init(introduced: date, due: date) }
        let partialProgress = progress
        let partial = StudyPlanner(cards: cards, progress: partialProgress, goal: 10, at: date, calendar: calendar)
        XCTAssertFalse(partial.reachedGoalToday)
        XCTAssertEqual(ReadingRecommendationEngine.recommend(stories: candidates, statuses: partial.status,
            progress: partialProgress, recalls: [], records: [:], at: date, calendar: calendar,
            previousStoryID: breakfast.id, passageIndex: index, lessonIDs: Set(train.targetWordIds),
            introducedToday: reinforced)?.storyID, breakfast.id)

        for id in lessonIDs { progress[id] = .init(introduced: date, due: date) }
        let after = StudyPlanner(cards: cards, progress: progress, goal: 10, at: date, calendar: calendar)
        XCTAssertTrue(after.reachedGoalToday)
        for opened in [false, true] {
            let container = try ModelContainer(for: ReadingProgress.self, DailyReadingPick.self,
                                               configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            let context = container.mainContext
            _ = try ReadingStore.dailyStoryID(at: date, calendar: calendar,
                availableIDs: Set(candidates.map(\.id)), in: context) { _ in train.id }
            if opened {
                try ReadingStore.lockDailyStory(train.id, at: date, calendar: calendar, in: context)
            }
            let partialPick = try ReadingStore.dailyAssignment(stories: candidates, planner: partial,
                progress: partialProgress, recalls: [], records: [:], at: date, calendar: calendar,
                in: context, passageIndex: index)
            XCTAssertEqual(partialPick?.storyID, opened ? train.id : breakfast.id)
            let pick = try ReadingStore.dailyAssignment(stories: candidates, planner: after, progress: progress,
                recalls: [], records: [:], at: date, calendar: calendar, in: context, passageIndex: index)
            XCTAssertEqual(pick?.storyID, opened ? train.id : breakfast.id)
            XCTAssertEqual(pick?.isLocked == true, opened)
        }
    }

    func testFifthVocabularyLessonPreparesLearnerForASmallBookshop() throws {
        let (stories, cards) = try load()
        let story = try XCTUnwrap(stories.first { $0.titleEn == "A Small Bookshop" })
        let targets = Set(story.targetWordIds)
        var progress: [String: StudyPlanner.Progress] = [:]
        for day in 0..<5 {
            let date = try XCTUnwrap(calendar.date(byAdding: .day, value: day, to: now))
            let planner = StudyPlanner(cards: cards, progress: progress, goal: 10, at: date, calendar: calendar)
            XCTAssertEqual(planner.newCards.count, 10)
            let ids = Set(planner.newCards.map(\.id))
            if day < 4 {
                XCTAssertTrue(targets.isDisjoint(with: ids))
            } else {
                XCTAssertTrue(targets.isSubset(of: ids))
            }
            for card in try XCTUnwrap(planner.dailyPlan).cards {
                let old = progress[card.id]
                let next = Schedule(days: old?.days ?? 0, streak: old?.streak ?? 0, due: old?.due ?? date)
                    .rated(.good, at: date, calendar: calendar)
                progress[card.id] = .init(introduced: old?.introduced ?? date, due: next.due,
                                          days: next.days, streak: next.streak)
            }
        }
    }

    func testFamiliarHighlightsShareTheCountAndResolveInflectionsToBaseEntries() throws {
        let (stories, cards) = try load()
        let train = try XCTUnwrap(stories.first)
        let trainIndex = ReadingPassageIndex(stories: stories, cards: cards)
        let originalSeven = Set(train.targetWordIds)
        let additionalWords = Set(cards.filter { ["morning", "late", "friend"].contains($0.word) }.map(\.id))
        let originalTen = originalSeven.union(additionalWords)
        XCTAssertEqual(trainIndex.familiarity(for: train, encountered: originalSeven).familiarPassageIDs, originalSeven)
        XCTAssertEqual(trainIndex.familiarity(for: train, encountered: originalTen).familiarPassageIDs.count, 10)
        XCTAssertEqual(Set(trainIndex.matches(for: train).map(\.id)).intersection(originalTen), originalTen)

        let words = ["ticket", "leave", "early", "station", "wait", "arrive", "meet", "morning", "late", "stop"]
        let vocabulary = cards.filter { words.contains($0.word) }
        let story = ReadingStory(
            id: train.id, titleEn: train.titleEn, titleFa: train.titleFa, level: train.level,
            targetWords: train.targetWords, targetWordIds: train.targetWordIds,
            textEn: "Morning, tickets! Leaves, left, leaving. Early at the station. Waits, waited, waiting. "
                + "Arrives, arrived, arriving. Meets, met, meeting. Late; stopped. Ticketing and lately.",
            textFa: train.textFa, questions: train.questions
        )
        let index = ReadingPassageIndex(stories: [story], cards: vocabulary)
        let matches = index.matches(for: story)
        let familiarSeven = Set(vocabulary.filter { words.prefix(7).contains($0.word) }.map(\.id))
        let familiarTen = Set(vocabulary.map(\.id))
        for (encountered, count) in [(familiarSeven, 7), (familiarTen, 10)] {
            let familiar = index.familiarity(for: story, encountered: encountered).familiarPassageIDs
            XCTAssertEqual(familiar.count, count)
            XCTAssertEqual(Set(matches.filter { encountered.contains($0.id) }.map(\.id)), familiar)
        }
        let surfaceForms = Dictionary(grouping: matches, by: \.id)
            .mapValues { $0.map { String(story.textEn[$0.range]) } }
        XCTAssertEqual(surfaceForms["en-leave-verb"], ["Leaves", "left", "leaving"])
        XCTAssertEqual(surfaceForms["en-arrive-verb"], ["Arrives", "arrived", "arriving"])
        XCTAssertEqual(surfaceForms["en-meet-verb"], ["Meets", "met", "meeting"])
        XCTAssertEqual(surfaceForms["en-wait-verb"], ["Waits", "waited", "waiting"])
        XCTAssertEqual(surfaceForms["en-ticket-noun"], ["tickets"])
        XCTAssertFalse(matches.contains { ["Ticketing", "lately"].contains(String(story.textEn[$0.range])) })
    }

    func testMissingBagOnlyHighlightsWordsAfterIntroduction() throws {
        let (stories, cards) = try load()
        let story = try XCTUnwrap(stories.first { $0.titleEn == "The Missing Bag" })
        let index = ReadingPassageIndex(stories: stories, cards: cards)
        let encountered = Set(cards.filter { ["leave", "find", "bag", "help", "close", "need"].contains($0.word) }.map(\.id))
        let familiarity = index.familiarity(for: story, encountered: encountered)
        let highlights = index.matches(for: story).compactMap { match in
            familiarity.highlight(for: match.id).map { (match, $0) }
        }

        XCTAssertEqual(familiarity.familiarPassageIDs.count, 6)
        XCTAssertEqual(highlights.count, 8)
        XCTAssertTrue(highlights.allSatisfy { $0.1 == .familiar })
        let unintroduced = index.matches(for: story).filter { ["en-open-verb", "en-remember-verb"].contains($0.id) }
        XCTAssertEqual(unintroduced.map { String(story.textEn[$0.range]) }, ["opens", "remember"])
        XCTAssertTrue(unintroduced.allSatisfy { familiarity.highlight(for: $0.id) == nil })
        let updated = index.familiarity(for: story, encountered: encountered.union(["en-open-verb"]))
        XCTAssertEqual(updated.familiarPassageIDs.count, 7)
        XCTAssertEqual(updated.highlight(for: "en-open-verb"), .familiar)

        let duringLessonDay = index.familiarity(for: story, encountered: encountered.union(["en-open-verb"]),
                                               introducedToday: ["en-open-verb"])
        XCTAssertEqual(duringLessonDay.todayPassageIDs, ["en-open-verb"])
        XCTAssertEqual(duringLessonDay.previouslyStudiedPassageIDs, encountered)
        XCTAssertEqual(duringLessonDay.highlight(for: "en-open-verb"), .today)
        XCTAssertEqual(duringLessonDay.highlight(for: "en-find-verb"), .familiar)
        XCTAssertNil(duringLessonDay.highlight(for: "en-remember-verb"))
    }

    func testPassageFamiliarityCountsDistinctFormsAndSeparateTargets() throws {
        let (stories, cards) = try load()
        let story = try XCTUnwrap(stories.first { $0.titleEn == "A Healthier Habit" })
        let index = ReadingPassageIndex(stories: stories, cards: cards)
        let known = Set(cards.filter { ["phone", "bed", "doctor", "morning", "week"].contains($0.word) }.map(\.id))
        let result = index.familiarity(for: story, encountered: known)
        XCTAssertEqual(result.familiarPassageIDs, known)
        XCTAssertTrue(result.familiarTargetIDs.isEmpty)
        XCTAssertGreaterThan(result.rankingBonus, 0)
        XCTAssertEqual(index.familiarity(for: story, encountered: []).rankingBonus, 0)

        var duplicate = try XCTUnwrap(cards.first { $0.word == "phone" })
        duplicate.id = "personal-another-phone"
        let ambiguous = ReadingPassageIndex(stories: stories, cards: cards + [duplicate])
        let phoneID = try XCTUnwrap(cards.first { $0.word == "phone" }?.id)
        XCTAssertFalse(ambiguous.familiarity(for: story, encountered: known).passageIDs.contains(phoneID))
    }

    @MainActor func testPassageFamiliarityImprovesNextPickWhilePreservingSavedAssignment() throws {
        let (stories, cards) = try load()
        let candidates = Array(stories.prefix(2))
        let train = candidates[0]
        let breakfast = candidates[1]
        let index = ReadingPassageIndex(stories: candidates, cards: cards)
        let container = try ModelContainer(for: ReadingProgress.self, DailyReadingPick.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        func assign(_ progress: [String: StudyPlanner.Progress], date: Date) throws -> String? {
            let planner = StudyPlanner(cards: cards, progress: progress, goal: 10, at: date, calendar: calendar)
            return try ReadingStore.dailyAssignment(stories: candidates, planner: planner, progress: progress,
                recalls: [], records: [:], at: date, calendar: calendar, in: context, passageIndex: index)?.storyID
        }
        XCTAssertEqual(try assign([:], date: now), train.id)
        try ReadingStore.lockDailyStory(train.id, at: now, calendar: calendar, in: context)
        let nextDay = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: now))
        let known = Dictionary(uniqueKeysWithValues: cards.filter {
            ["father", "table", "laugh"].contains($0.word)
        }.map { ($0.id, StudyPlanner.Progress(introduced: now, due: nextDay)) })
        func recommend(_ progress: [String: StudyPlanner.Progress], at date: Date) -> String? {
            ReadingRecommendationEngine.recommend(stories: candidates, statuses: [:], progress: progress,
                recalls: [], records: [:], at: date, calendar: calendar, passageIndex: index)?.storyID
        }
        XCTAssertEqual(recommend(known, at: now.addingTimeInterval(-1)), train.id)
        XCTAssertEqual(recommend(known, at: now), breakfast.id)
        XCTAssertEqual(try assign(known, date: now), train.id)
        XCTAssertEqual(try assign(known, date: nextDay), breakfast.id)
    }

    func testReadinessPrefersReinforcementBeforeAvoidingYesterday() throws {
        let (stories, cards) = try load()
        let train = try XCTUnwrap(stories.first)
        let breakfast = stories[1]
        let travel = try XCTUnwrap(stories.first { $0.level != .a1 })
        let candidates = [train, breakfast, travel]
        let index = ReadingPassageIndex(stories: candidates, cards: cards)
        let recentBreakfast = Array(breakfast.targetWordIds.prefix(2))
        let recentTravel = travel.targetWordIds
        let trainWords = Array(train.targetWordIds.prefix(4))
        let older = try XCTUnwrap(calendar.date(byAdding: .day, value: -8, to: now))
        var progress = Dictionary(uniqueKeysWithValues: trainWords.map {
            ($0, StudyPlanner.Progress(introduced: older, due: now))
        })
        for id in recentBreakfast + recentTravel where progress[id] == nil {
            progress[id] = .init(introduced: now, due: now)
        }
        func pick(previous: String? = nil, records: [String: ReadingRecord] = [:]) -> String? {
            ReadingRecommendationEngine.recommend(stories: candidates, statuses: [:], progress: progress,
                recalls: [], records: records, at: now, calendar: calendar, previousStoryID: previous,
                passageIndex: index)?.storyID
        }

        XCTAssertEqual(pick(previous: train.id), train.id)
        let completed = ReadingRecord(read: true, bestScore: 3, recentScore: 3, attempts: 1, lastCompletion: now)
        XCTAssertNotEqual(pick(records: [train.id: completed]), train.id)
        for id in breakfast.targetWordIds where progress[id] == nil {
            progress[id] = .init(introduced: now, due: now)
        }
        XCTAssertEqual(pick(previous: train.id), breakfast.id)
        XCTAssertNotEqual(pick(previous: train.id, records: [
            train.id: completed, breakfast.id: completed, travel.id: completed
        ]), train.id)
    }

    func testRecommendationsRespondToDifferentLearnersAndDifficultWords() throws {
        let (stories, cards) = try load()
        let travel = ["en-airport-noun", "en-airline-noun"]
        let professional = ["en-opportunity-noun", "en-consider-verb"]
        func recommend(_ ids: [String], misses: [Recall] = [],
                       records: [String: ReadingRecord] = [:]) throws -> ReadingRecommendationEngine.Recommendation {
            let yesterday = now.addingTimeInterval(-86_400)
            let progress = Dictionary(uniqueKeysWithValues: ids.map {
                ($0, StudyPlanner.Progress(introduced: yesterday, due: now))
            })
            let planner = StudyPlanner(cards: cards, progress: progress, goal: 5,
                                       at: now, calendar: calendar, recalls: misses)
            return try XCTUnwrap(ReadingRecommendationEngine.recommend(
                stories: stories, statuses: planner.status, progress: progress,
                recalls: misses, records: records, at: now
            ))
        }
        let airport = try recommend(travel)
        let email = try recommend(professional)
        XCTAssertEqual(airport.storyID, "elfy-reading-06")
        XCTAssertEqual(Set(airport.matchingVocabularyIDs), Set(travel))
        XCTAssertEqual(email.storyID, "elfy-reading-15")
        XCTAssertEqual(Set(email.matchingVocabularyIDs), Set(professional))
        let misses = [-600.0, 0.0].map {
            Recall(cardID: travel[0], date: now.addingTimeInterval($0), rating: .again)
        }
        XCTAssertGreaterThan(try recommend(travel, misses: misses).score, airport.score)
        let completed = ReadingRecord(read: true, bestScore: 3, recentScore: 3, attempts: 1, lastCompletion: now)
        let alternative = try recommend(travel + professional, misses: misses, records: [airport.storyID: completed])
        XCTAssertEqual(alternative.storyID, email.storyID)
    }

    func testQuizAcceptsOneAnswerPerQuestionAndStartsRetryWithZeroScore() throws {
        let story = try XCTUnwrap(load().stories.first)
        var quiz = ReadingQuiz(questions: story.questions)
        quiz.advance()
        quiz.select(-1)
        XCTAssertEqual(quiz.index, 0)
        XCTAssertNil(quiz.selection)
        for question in story.questions {
            quiz.select(question.correctIndex)
            quiz.select((question.correctIndex + 1) % 4)
            XCTAssertEqual(quiz.selection, question.correctIndex)
            XCTAssertEqual(quiz.isFinalAnswer, quiz.index == 2)
            quiz.advance()
        }
        XCTAssertEqual(quiz.score, 3)
        XCTAssertNil(quiz.current)
        quiz = ReadingQuiz(questions: story.questions)
        XCTAssertEqual(quiz.score, 0)
        XCTAssertEqual(quiz.index, 0)
        XCTAssertNil(quiz.selection)
    }

    @MainActor func testDailyStorySurvivesOtherReadingVocabularyChangesAndRelaunch() throws {
        let (stories, _) = try load()
        let first = stories[0]
        let ids = Set(stories.map(\.id))
        var calendar = calendar
        calendar.timeZone = .gmt
        let start = calendar.startOfDay(for: now).addingTimeInterval(60)
        let later = start.addingTimeInterval(600)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("reading.store")

        do {
            let container = try ReadingStore.makeContainer(at: url)
            let context = container.mainContext
            let selected = try ReadingStore.dailyStoryID(at: start, calendar: calendar, availableIDs: ids,
                                                         in: context) { _ in first.id }
            XCTAssertEqual(selected, first.id)
            try ReadingStore.markRead(first.id, at: later, in: context)
            XCTAssertEqual(try ReadingStore.records(in: context)[first.id]?.completed, false)
            for story in stories[1...5] {
                try ReadingStore.complete(story, score: 2, at: later, in: context)
            }
            XCTAssertEqual(try ReadingStore.dailyStoryID(at: later, calendar: calendar, availableIDs: ids,
                                                        in: context) { _ in
                XCTFail("Reranked today's story after other reading or a new vocabulary match")
                return stories[6].id
            }, first.id)

            // Both the Today shortcut and the library finish via ReadingStore.complete.
            try ReadingStore.complete(first, score: 0, at: later, in: context)
            let completed = try XCTUnwrap(ReadingStore.records(in: context)[first.id])
            XCTAssertTrue(completed.completed)
            XCTAssertEqual(completed.recentScore, 0)
            XCTAssertTrue(ReadingFilter.all.includes(first, record: completed))
            XCTAssertTrue(ReadingFilter.read.includes(first, record: completed))
            XCTAssertEqual(try ReadingStore.dailyStoryID(at: later, calendar: calendar, availableIDs: ids,
                                                        in: context) { _ in
                XCTFail("Completion replaced today's story")
                return nil
            }, first.id)
        }
        let reopened = try ReadingStore.makeContainer(at: url)
        let context = reopened.mainContext
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: later, calendar: calendar, availableIDs: ids,
                                                    in: context) { _ in
            XCTFail("Reopening the store should reuse today's pick")
            return nil
        }, first.id)
        XCTAssertEqual(try ReadingStore.records(in: context)[first.id]?.recentScore, 0)

        let tomorrow = try XCTUnwrap(calendar.date(byAdding: .day, value: 1, to: later))
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: tomorrow, calendar: calendar, availableIDs: ids,
                                                    in: context) { previous in
            XCTAssertEqual(previous, first.id)
            return stories[6].id
        }, stories[6].id)
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: later, calendar: calendar, availableIDs: ids,
                                                    in: context) { _ in nil }, first.id)

        let afterAbsence = try XCTUnwrap(calendar.date(byAdding: .day, value: 5, to: later))
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: afterAbsence, calendar: calendar, availableIDs: ids,
                                                    in: context) { previous in
            XCTAssertNil(previous)
            return stories[7].id
        }, stories[7].id)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DailyReadingPick>()), 3)
    }

    func testDailyRankingAvoidsYesterdayAndCanRerecommendCompletedStories() throws {
        let (stories, _) = try load()
        let first = stories[0]
        let second = stories[1]
        let records = Dictionary(uniqueKeysWithValues: stories.enumerated().map { index, story in
            let completion = now.addingTimeInterval(Double(index - stories.count) * 86_400)
            return (story.id, ReadingRecord(read: true, bestScore: 3, recentScore: 3,
                                            attempts: 1, lastCompletion: completion))
        })
        XCTAssertEqual(records.count, 42)
        func pick(previous: String? = nil) -> String? {
            ReadingRecommendationEngine.recommend(stories: stories, statuses: [:], progress: [:], recalls: [],
                                                  records: records, at: now, calendar: calendar,
                                                  previousStoryID: previous)?.storyID
        }
        XCTAssertEqual(pick(), first.id)
        XCTAssertEqual(pick(previous: first.id), second.id)
        XCTAssertEqual(pick(previous: first.id), second.id)
    }

    @MainActor func testLocalDayAcrossDaylightSavingTimezoneAndMissingStory() throws {
        var eastern = calendar
        eastern.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        let dates = ISO8601DateFormatter()
        func time(_ value: String) throws -> Date { try XCTUnwrap(dates.date(from: value)) }
        let springStart = try time("2026-03-08T05:10:00Z")
        let springMidnight = try time("2026-03-09T04:00:00Z")
        XCTAssertLessThan(springMidnight.timeIntervalSince(springStart), 86_400)
        XCTAssertEqual(ReadingDay(at: springStart, calendar: eastern),
                       ReadingDay(at: springMidnight.addingTimeInterval(-1), calendar: eastern))
        XCTAssertNotEqual(ReadingDay(at: springStart, calendar: eastern),
                          ReadingDay(at: springMidnight, calendar: eastern))
        let fallStart = try time("2026-11-01T04:10:00Z")
        let fallEnd = try time("2026-11-02T04:50:00Z")
        XCTAssertGreaterThan(fallEnd.timeIntervalSince(fallStart), 86_400)
        XCTAssertEqual(ReadingDay(at: fallStart, calendar: eastern), ReadingDay(at: fallEnd, calendar: eastern))

        let schema = Schema([DailyReadingPick.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
        let context = container.mainContext
        var utc = calendar
        utc.timeZone = .gmt
        let instant = try time("2026-03-09T01:00:00Z")
        let ids: Set<String> = ["first", "second", "replacement"]
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: instant, calendar: eastern, availableIDs: ids,
                                                    in: context) { _ in "first" }, "first")
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: instant, calendar: utc, availableIDs: ids,
                                                    in: context) { previous in
            XCTAssertEqual(previous, "first")
            return "second"
        }, "second")
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: instant, calendar: eastern, availableIDs: ids,
                                                    in: context) { _ in nil }, "first")
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: instant, calendar: eastern, availableIDs: ["replacement"],
                                                    in: context) { _ in "replacement" }, "replacement")
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DailyReadingPick>()), 2)
    }

    @MainActor func testAddingDailyPicksPreservesExistingReadingHistory() throws {
        let story = try XCTUnwrap(load().stories.first)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("reading.store")
        do {
            let oldSchema = Schema([ReadingProgress.self])
            let configuration = ModelConfiguration("ReadingProgress", schema: oldSchema, url: url)
            let oldContainer = try ModelContainer(for: oldSchema, configurations: [configuration])
            try ReadingStore.complete(story, score: 2, at: now, in: oldContainer.mainContext)
        }
        let upgraded = try ReadingStore.makeContainer(at: url)
        let context = upgraded.mainContext
        XCTAssertEqual(try ReadingStore.records(in: context)[story.id]?.bestScore, 2)
        XCTAssertEqual(try ReadingStore.dailyStoryID(at: now, calendar: calendar, availableIDs: [story.id],
                                                    in: context) { _ in story.id }, story.id)
        XCTAssertEqual(try ReadingStore.records(in: context)[story.id]?.attempts, 1)
    }

    @MainActor func testReadingProgressSurvivesReopenWithoutChangingFlashcardReviews() throws {
        let (stories, cards) = try load()
        let story = try XCTUnwrap(stories.first)
        let card = try XCTUnwrap(cards.first { $0.id == story.targetWordIds.first })
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let readingURL = directory.appendingPathComponent("ReadingProgress.store")
        let vocabulary = try ModelContainer(for: PersonalCard.self, ReviewState.self, ReviewEvent.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let vocabularyContext = vocabulary.mainContext
        try ReviewStore.record(card, rating: .good, attemptID: UUID(), date: now, in: vocabularyContext,
                               calendar: calendar)
        let originalDue = try XCTUnwrap(vocabularyContext.fetch(FetchDescriptor<ReviewState>()).first).due
        let latest = now.addingTimeInterval(300)
        do {
            let reading = try ReadingStore.makeContainer(at: readingURL)
            let context = reading.mainContext
            try ReadingStore.markRead(story.id, at: now, in: context)
            let readOnly = try XCTUnwrap(ReadingStore.records(in: context)[story.id])
            XCTAssertTrue(readOnly.read)
            XCTAssertFalse(readOnly.completed)
            XCTAssertNil(readOnly.recentScore)
            try ReadingStore.complete(story, score: 3, at: now, in: context)
            try ReadingStore.complete(story, score: 1, at: latest, in: context)
            try ReadingStore.markRead(story.id, at: latest, in: context)
        }
        let reopened = try ReadingStore.makeContainer(at: readingURL)
        let records = try ReadingStore.records(in: reopened.mainContext)
        let record = try XCTUnwrap(records[story.id])
        XCTAssertEqual(records.count, 1)
        XCTAssertTrue(record.completed)
        XCTAssertEqual(record.bestScore, 3)
        XCTAssertEqual(record.recentScore, 1)
        XCTAssertEqual(record.attempts, 2)
        XCTAssertEqual(record.lastCompletion, latest)

        let states = try vocabularyContext.fetch(FetchDescriptor<ReviewState>())
        let state = try XCTUnwrap(states.first)
        XCTAssertEqual(states.count, 1)
        XCTAssertEqual(state.introduced, now)
        XCTAssertEqual(state.due, originalDue)
        XCTAssertEqual(state.days, 2)
        XCTAssertEqual(state.streak, 1)
        XCTAssertEqual(try vocabularyContext.fetchCount(FetchDescriptor<ReviewEvent>()), 1)
        let planner = StudyPlanner(cards: cards, progress: [card.id: state.progress], goal: 5,
                                   at: now, calendar: calendar)
        XCTAssertEqual(planner.introducedToday, 1)
        XCTAssertEqual(planner.newCards.count, 4)
    }
}
