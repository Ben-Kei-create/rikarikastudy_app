import XCTest
@testable import doparika

@MainActor
final class DeepSeaReleaseTests: XCTestCase {
    override func tearDown() { FeatureFlags.testOverride = nil }

    func testPublicDeepSeaThresholdsAndTenAnswersPerLevel() throws {
        FeatureFlags.testOverride = nil
        XCTAssertTrue(FeatureFlags.shippedStages.contains(.sea))
        XCTAssertEqual(LevelCalculator.xpThreshold(for: 60), 18220)
        XCTAssertEqual(LevelCalculator.xpThreshold(for: 61), 18420)
        XCTAssertEqual(LevelCalculator.xpThreshold(for: 100), 26220)
        for level in 60..<100 { XCTAssertEqual(LevelCalculator.xpToNext(from: level), 200) }
        XCTAssertEqual((LevelCalculator.xpThreshold(for: 100) - LevelCalculator.xpThreshold(for: 61)) / 20, 390)
        let before = try TestEnv(xp: 18419)
        XCTAssertEqual(before.model.currentStage, .sky)
        before.model.record(question: before.model.repository.questions(for: .sky)[0], correct: true)
        XCTAssertEqual(before.model.currentStage, .sea)
        XCTAssertEqual(before.model.xpPerCorrect(for: .sky), 10)
        XCTAssertEqual(before.model.xpPerCorrect(for: .sea), 20)
    }

    func testOldSpaceNoticeDoesNotHideTheDeepSeaUpdate() throws {
        let env = try TestEnv(xp: 20000)
        let flags = UserDefaults(suiteName: "old-space-\(UUID().uuidString)")!
        flags.set(true, forKey: "spaceUpdateNoticeSeen")
        flags.set(true, forKey: "spaceClearCelebrated")
        let upgraded = AppModel(context: env.container.mainContext, flags: flags)
        XCTAssertEqual(upgraded.totalXP, 20000)
        XCTAssertEqual(upgraded.levelInfo.level, 68)
        XCTAssertEqual(upgraded.pendingUpdateNotice(), .seaOpen)
        upgraded.dismissUpdateNotice()
        XCTAssertNil(AppModel(context: env.container.mainContext, flags: flags).pendingUpdateNotice())
    }

    func testCapKeepsSavingXPAndClearSurvivesLeavingBeforeResults() throws {
        let env = try TestEnv(xp: LevelCalculator.xpThreshold(for: 100) - 20)
        env.model.dismissUpdateNotice()
        env.model.record(question: env.model.repository.questions(for: .sea)[0], correct: true)
        let reopened = AppModel(context: env.container.mainContext, flags: env.model.flags)
        XCTAssertEqual(reopened.levelInfo.level, 100)
        XCTAssertTrue(reopened.claimSeaClear())
        XCTAssertFalse(AppModel(context: env.container.mainContext, flags: env.model.flags).claimSeaClear())
        reopened.record(question: reopened.repository.questions(for: .sea)[1], correct: true)
        XCTAssertEqual(reopened.totalXP, 26240)
        XCTAssertEqual(reopened.levelInfo.level, 100)
        XCTAssertTrue(reopened.levelInfo.isMax)
    }

    func testSeaClearRequiresTheMilestoneAndAReleasedStage() throws {
        XCTAssertFalse(try TestEnv(xp: 26219).model.claimSeaClear())
        FeatureFlags.testOverride = false
        XCTAssertFalse(try TestEnv(xp: 1_000_000).model.claimSeaClear())
    }

    func testAlreadyCompleteUpdateNoticeDoesNotCelebrateAgain() throws {
        let env = try TestEnv(xp: 100000)
        XCTAssertEqual(env.model.pendingUpdateNotice(), .seaCleared)
        env.model.dismissUpdateNotice()
        XCTAssertFalse(env.model.claimSeaClear())
        XCTAssertEqual(env.model.totalXP, 100000)
        env.model.resetProgress()
        XCTAssertNil(env.model.pendingUpdateNotice())
        XCTAssertFalse(env.model.claimSeaClear())
    }

    func testPublicDeepSeaHasThirtyQuestionRunsAndAFullCollection() throws {
        let env = try TestEnv(xp: LevelCalculator.xpThreshold(for: 81))
        let questions = env.model.makeSession()
        XCTAssertEqual(questions.count, 30)
        XCTAssertEqual(Set(questions.map(\.id)).count, 30)
        XCTAssertTrue(questions.allSatisfy { $0.stage == .sea })
        XCTAssertEqual(env.model.repository.questions(for: .sea).count, 300)
        let encountered = questions[0]
        env.model.record(question: encountered, correct: false)
        let reopened = AppModel(context: env.container.mainContext, flags: env.model.flags)
        XCTAssertTrue(reopened.unlockedIDs.contains(encountered.id))
        let rows = CollectionService.rows(for: .sea, questions: reopened.repository.questions,
                                          unlockedIDs: reopened.unlockedIDs)
        XCTAssertEqual(rows.count, 300)
        XCTAssertEqual(rows.filter { $0.question != nil }.map(\.id), [encountered.id])
    }

    func testMissingCorruptOrShortSeaDataFallsBackWithoutAwardingClear() throws {
        let bundled: (Stage) -> Data? = { stage in
            Bundle.main.url(forResource: stage.questionsResource, withExtension: "json")
                .flatMap { try? Data(contentsOf: $0) }
        }
        let short = try JSONEncoder().encode(Array(QuestionRepository().questions(for: .sea).prefix(20)))
        for replacement in [nil, Data("broken".utf8), short] as [Data?] {
            let repo = QuestionRepository(loader: { $0 == .sea ? replacement : bundled($0) })
            let env = try TestEnv(xp: 26220)
            let model = AppModel(context: env.container.mainContext, repository: repo, flags: env.model.flags)
            XCTAssertFalse(repo.isPlayable(.sea))
            XCTAssertEqual(model.currentStage, .sky)
            XCTAssertEqual(model.stagesWithoutQuestions, [.sea])
            XCTAssertTrue(model.makeSession(stage: .sea).allSatisfy { $0.stage == .sky })
            XCTAssertFalse(model.claimSeaClear())
            XCTAssertEqual(model.totalXP, 26220)
        }
    }
}
