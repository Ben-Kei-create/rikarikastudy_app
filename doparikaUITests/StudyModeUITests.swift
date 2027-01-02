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
}
