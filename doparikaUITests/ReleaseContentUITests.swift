import XCTest

final class ReleaseContentUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(ids: [String], large: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-debugXP", "13220", "-debugCorrectIsA", "YES",
                               "-debugQuestionIDs", ids.joined(separator: ","),
                               "-UIPreferredContentSizeCategoryName", large ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryL"]
        app.launch()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.firstMatch.buttons["OK"].tap() }
        return app
    }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = name; image.lifetime = .keepAlways; add(image)
    }

    private func answer(_ app: XCUIApplication, id: String, wrong: Bool = false) {
        XCTAssertTrue(app.staticTexts["question-\(id)"].waitForExistence(timeout: 5), "expected question \(id)")
        let choice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", wrong ? "B" : "A")).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 4))
        choice.tap()
        let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 4))
        XCTAssertTrue(next.isHittable)
        let screen = app.windows.firstMatch.frame
        XCTAssertGreaterThanOrEqual(next.frame.minX, screen.minX - 1)
        XCTAssertLessThanOrEqual(next.frame.maxX, screen.maxX + 1)
        XCTAssertLessThanOrEqual(next.frame.maxY, screen.maxY + 1)
        next.tap()
    }

    func testAllFortyNewQuestionsCanBeAnsweredAndContinued() {
        for start in [1156, 1176] {
            let ids = (start..<(start + 20)).map { String(format: "%05d", $0) }
            let app = launch(ids: ids)
            app.buttons["スタート"].tap()
            for (index, id) in ids.enumerated() {
                answer(app, id: id)
                if index == 0 { capture(app, "new-question-after-\(id)") }
            }
            XCTAssertTrue(app.buttons["もう一度挑戦"].waitForExistence(timeout: 5))
            capture(app, "new-questions-\(start)-result")
            app.terminate()
        }
    }

    func testLargestTextQuestionsAndScrollableAnswerStats() {
        let ids = ["01160", "01156", "01184", "01188"]
        let app = launch(ids: ids, large: true)
        app.buttons["スタート"].tap()
        for (index, id) in ids.enumerated() { answer(app, id: id, wrong: index % 2 == 0) }
        capture(app, "large-question-after-four")
        app.terminate(); app.launch()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.firstMatch.buttons["OK"].tap() }
        app.buttons["コレクション"].tap()
        let open = app.buttons["open-answer-stats"]
        XCTAssertTrue(open.waitForExistence(timeout: 5)); open.tap()
        let stats = app.descendants(matching: .any)["answer-stats"]
        XCTAssertTrue(stats.waitForExistence(timeout: 5))
        XCTAssertFalse(stats.label.contains("これまでの回答 0問"), "answers must be reflected when the sheet opens")
        XCTAssertNotNil(stats.label.range(of: "不正解[1-9][0-9]*", options: .regularExpression))
        capture(app, "large-answer-stats-top")
        app.swipeUp(); app.swipeUp(); app.swipeUp()
        capture(app, "large-answer-stats-bottom")
        XCTAssertTrue(app.buttons["とじる"].isHittable)
        app.buttons["とじる"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
    }
}
