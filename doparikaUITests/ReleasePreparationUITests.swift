import XCTest

/// Reproducible store captures and regression coverage for the 1.1 review flow.
final class ReleasePreparationUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "store-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
    }

    private func launch(xp: Int, ids: String = "01506,00001,00002,00003,00004,00005,00006,00007,00008,00009") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugNoAds", "YES", "-settings.effects", "NO",
                               "-settings.bgm", "NO", "-settings.sfx", "NO"]
        app.launch()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.firstMatch.buttons["OK"].tap() }
        app.buttons["せってい"].tap()
        let reset = app.buttons["進行状況を初期化"]
        reveal(reset, in: app); reset.tap(); app.buttons["初期化する"].tap()
        app.terminate()
        app.launchArguments += ["-debugXP", String(xp), "-debugCorrectIsA", "YES", "-debugQuestionIDs", ids,
                                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryL"]
        app.launch()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.firstMatch.buttons["OK"].tap() }
        return app
    }

    func testStoreScreenshotsAndMistakeReview() {
        let app = launch(xp: 0)
        capture(app, "01-home")
        app.buttons["スタート"].tap()
        XCTAssertTrue(app.otherElements["figure"].waitForExistence(timeout: 5))
        capture(app, "02-earth")
        capture(app, "05-figure")
        for index in 0..<10 {
            let choice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", index == 0 ? "B" : "A")).firstMatch
            XCTAssertTrue(choice.waitForExistence(timeout: 5)); choice.tap()
            let next = app.buttons.matching(NSPredicate(format: "label == '次の問題へ' OR label == '結果を見る'")).firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            if index == 4 { capture(app, "06-combo") }
            next.tap()
        }
        XCTAssertTrue(app.descendants(matching: .any)["rank"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.descendants(matching: .any)["rank"].label, "ランク S")
        capture(app, "07-result")
        let review = app.buttons["まちがえた 1 問を復習"]
        reveal(review, in: app); review.tap()
        XCTAssertTrue(app.navigationBars["今回の復習"].waitForExistence(timeout: 5))
        app.cells.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["問題詳細"].waitForExistence(timeout: 5))
        capture(app, "10-review")
        app.terminate(); app.launch()
        app.buttons["実績"].tap()
        XCTAssertTrue(app.navigationBars["実績"].waitForExistence(timeout: 5))
        capture(app, "08-achievements")
        app.buttons["とじる"].tap()
        app.buttons["コレクション"].tap()
        XCTAssertTrue(app.navigationBars["コレクション"].waitForExistence(timeout: 5))
        capture(app, "09-collection")
        app.buttons["すべて"].tap()
        app.buttons["前回不正解"].tap()
        XCTAssertTrue(app.staticTexts["1問"].waitForExistence(timeout: 5))
        app.terminate(); app.launch()
        app.buttons["スタート"].tap()
        let answer = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'A'")).firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 5)); answer.tap()
        XCTAssertTrue(app.descendants(matching: .any)["review-success"].waitForExistence(timeout: 5))
        app.terminate()
        for (xp, id, name) in [(15000, "01132", "03-space"), (20000, "01029", "04-sea")] {
            let stage = launch(xp: xp, ids: id)
            stage.buttons["スタート"].tap()
            XCTAssertTrue(stage.staticTexts["question-\(id)"].waitForExistence(timeout: 5))
            capture(stage, name)
            stage.terminate()
        }
    }
}
