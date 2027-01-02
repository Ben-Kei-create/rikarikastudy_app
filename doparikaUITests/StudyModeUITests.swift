import XCTest
import UIKit

final class StudyModeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }
    func testStudyEntryAndProgress() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "0"]
        app.launch()
        let study = app.buttons["study-mode"]
        XCTAssertTrue(study.waitForExistence(timeout: 10))
        if !study.isHittable { app.swipeUp() }
        study.tap()
        let drill = app.buttons["drill-physics"]
        XCTAssertTrue(drill.waitForExistence(timeout: 5))
        drill.tap()
        XCTAssertTrue(app.staticTexts["第1問 / 10問"].waitForExistence(timeout: 5))
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(1)
            let w = app.windows.firstMatch.frame
            XCTAssertGreaterThan(w.width, w.height)
            XCTAssertTrue(app.staticTexts["第1問 / 10問"].exists)
        }
        // The practice screen shows a protected navigation action, not an accidental dismissal.
        app.buttons["中断"].tap()
        let resume = app.buttons["study-resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        resume.tap()
        XCTAssertTrue(app.staticTexts["第1問 / 10問"].waitForExistence(timeout: 5))
        app.buttons["中断"].tap()
        let exit = app.buttons["study-exit"]
        XCTAssertTrue(exit.waitForExistence(timeout: 10))
        exit.tap()
        XCTAssertTrue(app.buttons["drill-physics"].waitForExistence(timeout: 5))
    }

    func testQuestionArtworkInNormalQuizAndNativeFigureFallback() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "0",
                               "-debugQuestionIDs", "00009,01506",
                               "-settings.bgm", "NO", "-settings.sfx", "NO",
                               "-settings.effects", "NO", "-settings.haptics", "NO"]
        app.launch()
        let start = app.buttons["スタート"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        if !start.isHittable { app.swipeUp() }
        start.tap()
        let art = app.buttons["question-art-00009"]
        XCTAssertTrue(art.waitForExistence(timeout: 5))
        if !art.isHittable { app.swipeUp() }
        art.tap()
        XCTAssertTrue(app.buttons["閉じる"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["2倍に拡大"].exists)
        app.buttons["2倍に拡大"].tap()
        XCTAssertTrue(app.buttons["全体を表示"].exists)
        app.buttons["閉じる"].tap()
        let next = app.buttons["次の問題へ"]
        if !next.exists {
            let choice = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A'")).firstMatch
            if choice.exists && choice.isEnabled {
                if !choice.isHittable { app.swipeUp() }
                choice.tap()
            }
        }
        XCTAssertTrue(next.waitForExistence(timeout: 18))
        if !next.isHittable { app.swipeUp() }
        next.tap()
        XCTAssertTrue(app.staticTexts["question-01506"].waitForExistence(timeout: 5))
        XCTAssertFalse(art.exists)
    }

    func testDrillArtworkAndRetry() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "0",
                               "-debugStudyQuestionIDs", "00008"]
        app.launch()
        openStudy(app, button: "drill-physics")
        let art = app.buttons["question-art-00008"]
        XCTAssertTrue(art.waitForExistence(timeout: 5))
        let wrong = app.buttons["study-choice-A"]
        if !wrong.isHittable { app.swipeUp() }
        wrong.tap()
        finishToRetry(app)
        XCTAssertTrue(art.waitForExistence(timeout: 5))
    }

    func testMockArtworkAndRetry() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "0",
                               "-debugStudyQuestionIDs", "00009"]
        app.launch()
        openStudy(app, button: "mock-start")
        let art = app.buttons["question-art-00009"]
        XCTAssertTrue(art.waitForExistence(timeout: 5))
        let wrong = app.buttons["study-choice-B"]
        if !wrong.isHittable { app.swipeUp() }
        wrong.tap()
        finishToRetry(app)
        XCTAssertTrue(art.waitForExistence(timeout: 5))
    }

    private func openStudy(_ app: XCUIApplication, button: String) {
        let study = app.buttons["study-mode"]
        XCTAssertTrue(study.waitForExistence(timeout: 10))
        if !study.isHittable { app.swipeUp() }
        study.tap()
        let mode = app.buttons[button]
        XCTAssertTrue(mode.waitForExistence(timeout: 5))
        if !mode.isHittable { app.swipeUp() }
        mode.tap()
    }

    private func finishToRetry(_ app: XCUIApplication) {
        let result = app.buttons["結果を見る"]
        // On compact iPhones the immediate explanation appears below the illustration,
        // so the action may be outside the accessibility viewport until we scroll.
        reveal(result, in: app)
        result.tap()
        let retry = app.buttons["study-retry"]
        reveal(retry, in: app)
        retry.tap()
        XCTAssertTrue(app.staticTexts["第1問 / 1問"].waitForExistence(timeout: 5))
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication,
                        file: StaticString = #filePath, line: UInt = #line) {
        for _ in 0..<4 {
            if element.waitForExistence(timeout: 5), element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.waitForExistence(timeout: 10) && element.isHittable,
                      "Expected action to be visible and tappable after scrolling",
                      file: file, line: line)
    }
}
