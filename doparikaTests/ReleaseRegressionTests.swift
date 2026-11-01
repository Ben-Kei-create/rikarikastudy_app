import XCTest
@testable import doparika

@MainActor
final class ReleaseRegressionTests: XCTestCase {
    override func tearDown() { FeatureFlags.testOverride = nil }

    func testNewPlayerStaysExcludedAfterPlayingAndReopening() throws {
        let env = try TestEnv()
        XCTAssertNil(env.model.pendingUpdateNotice())
        let qs = env.model.repository.questions(for: .mountain)
        env.model.record(question: qs[0], correct: false)
        env.model.finishSession()
        XCTAssertNil(env.model.pendingUpdateNotice(), "even a zero-XP completed run is not an update")
        env.model.record(question: qs[1], correct: true)
        let reopened = AppModel(context: env.container.mainContext, flags: env.model.flags)
        XCTAssertNil(reopened.pendingUpdateNotice())
    }

    func testOldPlayerWithWrongAnswersOnlyStillGetsUpdateNotice() throws {
        let env = try TestEnv()
        env.model.record(question: env.model.repository.questions(for: .mountain)[0], correct: false)
        // This store already existed before the update, but has no XP or finished sessions.
        let flags = UserDefaults(suiteName: "legacy-flags-\(UUID().uuidString)")!
        let upgraded = AppModel(context: env.container.mainContext, flags: flags)
        XCTAssertEqual(upgraded.pendingUpdateNotice(), .seaComing(levelsToGo: 60))
        upgraded.dismissUpdateNotice()
        let reopened = AppModel(context: env.container.mainContext, flags: flags)
        XCTAssertNil(reopened.pendingUpdateNotice())
    }

    func testResetDoesNotCreateAnotherUpdateNotice() throws {
        let env = try TestEnv(xp: 15000)
        XCTAssertEqual(env.model.pendingUpdateNotice(), .seaComing(levelsToGo: 18))
        env.model.resetProgress()
        env.model.record(question: env.model.repository.questions(for: .mountain)[0], correct: true)
        env.model.finishSession()
        XCTAssertNil(env.model.pendingUpdateNotice())
    }

    func testSpaceClearSurvivesLeavingBeforeResultsAndRelaunch() throws {
        let env = try TestEnv(xp: LevelCalculator.xpThreshold(for: 60) - 20)
        env.model.dismissUpdateNotice()
        env.model.record(question: env.model.repository.questions(for: .sky)[0], correct: true)
        // No result view appeared before the app was closed.
        let reopened = AppModel(context: env.container.mainContext, flags: env.model.flags)
        XCTAssertEqual(reopened.levelInfo.level, 60)
        XCTAssertTrue(reopened.claimSpaceClear())
        let again = AppModel(context: env.container.mainContext, flags: env.model.flags)
        XCTAssertFalse(again.claimSpaceClear())
    }

    func testSpaceClearIsNotAwardedEarlyOrWhenUnshipped() throws {
        let env = try TestEnv(xp: LevelCalculator.xpThreshold(for: 60) - 1)
        XCTAssertFalse(env.model.claimSpaceClear())
        FeatureFlags.testOverride = false
        XCTAssertFalse(try TestEnv(xp: 1_000_000).model.claimSpaceClear())
    }
}
