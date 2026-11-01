import XCTest

/// Crossing Lv.31 during a run opens space: the result screen announces it.
final class StageUnlockUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    /// `-debugXP` only ever raises XP, and the simulator keeps progress between runs: wipe it first through
    /// the app's own "進行状況を初期化" so this test always starts from zero.
    private func resetProgress() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-settings.bgm", "NO", "-settings.sfx", "NO", "-settings.effects", "NO", "-settings.haptics", "NO"]
        app.launch()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.firstMatch.buttons["OK"].tap() }
        XCTAssertTrue(app.buttons["せってい"].waitForExistence(timeout: 8))
        app.buttons["せってい"].tap()
        let reset = app.buttons["進行状況を初期化"]
        for _ in 0..<5 {
            if reset.exists && reset.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(reset.waitForExistence(timeout: 4)); reset.tap()
        let confirm = app.buttons["初期化する"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 4)); confirm.tap()
        sleep(1)
        app.terminate()
    }

    func testResultAnnouncesSpaceWhenLevel31IsReached() {
        resetProgress()
        let app = XCUIApplication()
        // 10 XP below the Lv.31 threshold (12,420): the first correct answer crosses it.
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "12410", "-debugCorrectIsA", "YES",
                               "-settings.bgm", "NO", "-settings.sfx", "NO", "-settings.effects", "NO", "-settings.haptics", "NO"]
        app.launch()
        app.buttons["スタート"].tap()
        var n = 0
        while !app.buttons["もう一度挑戦"].exists && n < 30 {
            n += 1
            let a = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A'")).firstMatch
            XCTAssertTrue(a.waitForExistence(timeout: 6)); a.tap()
            let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 6)); next.tap()
        }
        XCTAssertTrue(app.buttons["もう一度挑戦"].waitForExistence(timeout: 6))
        let banner = app.descendants(matching: .any)["stage-unlocked"]
        XCTAssertTrue(banner.waitForExistence(timeout: 4), "space unlock banner is shown")
        XCTAssertTrue(banner.label.contains("宇宙"))
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "space-unlocked"; a.lifetime = .keepAlways; add(a)
        // The result screen offers a direct way into the new stage; the quiz that follows is a space run.
        let go = app.buttons["go-new-stage"]
        XCTAssertTrue(go.exists && go.isHittable, "\"宇宙へ進む\" is offered")
        go.tap()
        let progress = app.staticTexts["progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 6))
        XCTAssertTrue(progress.label.hasPrefix("第1問"), progress.label)
        app.buttons["pause"].tap()
        app.buttons["ホームへもどる"].tap()
        // Home now lists space as playable.
        XCTAssertTrue(app.buttons["stage-sky"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["stage-sky"].isEnabled)
    }

    /// Finishing space celebrates Lv.60, while the newly shipped deep sea keeps progress open.
    func testReachingLevel60CelebratesSpaceWithoutCappingProgress() {
        resetProgress()
        let app = XCUIApplication()
        // 10 XP below the Lv.60 threshold (18,220).
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "18210", "-debugCorrectIsA", "YES",
                               "-settings.bgm", "NO", "-settings.sfx", "NO", "-settings.effects", "NO", "-settings.haptics", "NO"]
        app.launch()
        app.buttons["スタート"].tap()
        var n = 0
        while !app.buttons["もう一度挑戦"].exists && n < 30 {
            n += 1
            let a = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", n == 1 ? "A" : "B")).firstMatch
            XCTAssertTrue(a.waitForExistence(timeout: 6)); a.tap()
            let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 6)); next.tap()
        }
        XCTAssertTrue(app.buttons["もう一度挑戦"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Lv.60"].exists)
        XCTAssertFalse(app.staticTexts["最高レベルです!"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["space-clear"].exists, "arrival celebrates on the result screen")
        XCTAssertFalse(app.buttons["go-new-stage"].exists, "deep sea opens at Lv.61, not Lv.60")
    }

    func testSpaceStageIsPlayableFromLevel35() {
        resetProgress()
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "13220", "-debugCorrectIsA", "YES", "-debugFigureFirst", "YES",
                               "-settings.bgm", "NO", "-settings.sfx", "NO", "-settings.effects", "NO", "-settings.haptics", "NO"]
        app.launch()
        app.buttons["スタート"].tap()
        let progress = app.staticTexts["progress"]
        XCTAssertTrue(progress.waitForExistence(timeout: 6))
        XCTAssertTrue(progress.label.hasSuffix("/ 20問"), "space runs have 20 questions: \(progress.label)")
        let figure = app.otherElements["figure"]
        XCTAssertTrue(figure.waitForExistence(timeout: 4), "the first space question carries a figure")
        let a = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A'")).firstMatch
        XCTAssertTrue(a.isHittable)
    }

    func testSavedSpacePlayerSeesDeepSeaUpdateOnlyOnce() {
        resetProgress()
        let app = XCUIApplication()
        let base = ["-debugNoAds", "YES", "-debugXP", "20000", "-settings.effects", "NO"]
        app.launchArguments = base + ["-spaceUpdateNoticeSeen", "YES", "-seaUpdateNoticeSeen", "NO"]
        app.launch()
        let alert = app.alerts["深海ステージが登場！"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS 'XP'")).firstMatch.exists)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "deep-sea-update-notice"; image.lifetime = .keepAlways; add(image)
        alert.buttons["OK"].tap()
        app.terminate()
        // Remove the argument override so the flag written by OK is read from saved preferences.
        app.launchArguments = base
        app.launch()
        XCTAssertFalse(app.alerts.firstMatch.waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["スタート"].waitForExistence(timeout: 5))
    }

    func testSpaceRunOpensPublicDeepSeaAndCollectionDefaultsToIt() {
        resetProgress()
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "18410", "-debugCorrectIsA", "YES",
                               "-settings.effects", "NO", "-settings.bgm", "NO", "-settings.sfx", "NO"]
        app.launch()
        app.buttons["スタート"].tap()
        for _ in 0..<20 {
            let a = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'A'")).firstMatch
            XCTAssertTrue(a.waitForExistence(timeout: 5)); a.tap()
            let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 5)); next.tap()
        }
        let banner = app.descendants(matching: .any)["stage-unlocked"]
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        XCTAssertTrue(banner.label.contains("深海"))
        let go = app.buttons["go-new-stage"]
        for _ in 0..<4 { if go.isHittable { break }; app.swipeUp() }
        XCTAssertTrue(go.isHittable); go.tap()
        XCTAssertTrue(app.staticTexts["progress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["progress"].label.hasSuffix("/ 20問"))
        app.buttons["pause"].tap()
        app.buttons["ホームへもどる"].tap()
        app.buttons["コレクション"].tap()
        let sea = app.segmentedControls.buttons["深海"]
        XCTAssertTrue(sea.waitForExistence(timeout: 5)); XCTAssertTrue(sea.isSelected)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "public-deep-sea-collection"; image.lifetime = .keepAlways; add(image)
    }

    func testLevel100FinishesTheDeepSeaAndCanRestart() {
        resetProgress()
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "26210", "-debugCorrectIsA", "YES",
                               "-settings.effects", "NO", "-settings.bgm", "NO", "-settings.sfx", "NO"]
        app.launch()
        app.buttons["スタート"].tap()
        XCTAssertTrue(app.staticTexts["progress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["progress"].label.hasSuffix("/ 30問"))
        for _ in 0..<30 {
            let a = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'A'")).firstMatch
            XCTAssertTrue(a.waitForExistence(timeout: 5)); a.tap()
            let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 5)); next.tap()
        }
        XCTAssertTrue(app.descendants(matching: .any)["sea-clear"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["space-clear"].exists,
                       "the final milestone replaces the older space banner")
        XCTAssertTrue(app.staticTexts["Lv.100"].exists)
        XCTAssertTrue(app.staticTexts["最高レベルです!"].exists)
        XCTAssertFalse(app.buttons["go-new-stage"].exists)
        let restart = app.buttons["もう一度挑戦"]
        for _ in 0..<5 { if restart.isHittable { break }; app.swipeUp() }
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "deep-sea-level-100"; image.lifetime = .keepAlways; add(image)
        XCTAssertTrue(restart.isHittable); restart.tap()
        XCTAssertTrue(app.staticTexts["progress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["progress"].label.hasPrefix("第1問"))
    }
}
