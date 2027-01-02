import XCTest
@testable import doparika

final class StudySessionTests: XCTestCase {
    func bank() -> [Question] {
        StudySubject.allCases.flatMap { subject in
            (0..<12).map { n in
                Question(id: "\(subject.rawValue)-\(n)", stage: .mountain, grade: 1, subject: subject.rawValue,
                         difficulty: 1, question: "問題", choices: [Choice(id: "a", text: "正解"), Choice(id: "b", text: "誤答")],
                         correctChoiceId: "a", explanation: "解説", figure: nil)
            }
        }
    }
    func testDrillOnlyUsesChosenSubjectAndIgnoresDuplicateAnswers() {
        var session = StudySession(kind: .drill(.physics), bank: bank())
        XCTAssertEqual(session.questions.count, 10)
        XCTAssertTrue(session.questions.allSatisfy { $0.subject == "physics" })
        session.answer("a")
        session.answer("b")
        XCTAssertEqual(session.correctCount, 1)
        session.next()
        XCTAssertEqual(session.index, 1)
        session.next()
        XCTAssertEqual(session.index, 1)
    }
    func testMockBalancesDomainsAndExpires() {
        let start = Date(timeIntervalSince1970: 1)
        var s = StudySession(kind: .mock, bank: bank(), now: start)
        XCTAssertEqual(s.questions.count, 20)
        for subject in StudySubject.allCases {
            XCTAssertEqual(s.questions.filter { $0.subject == subject.rawValue }.count, 5)
        }
        XCTAssertEqual(s.remaining(at: start), 900)
        s.answer("a", at: start)
        s.next(at: start)
        s.answer("a", at: start.addingTimeInterval(900))
        XCTAssertTrue(s.finished)
        XCTAssertEqual(s.correctCount, 1)
        XCTAssertEqual(s.review.count, 19)
    }
    func testEmptyAndDuplicateBanks() {
        XCTAssertTrue(StudySession(kind: .mock, bank: []).finished)
        let q = bank()[0]
        XCTAssertEqual(StudySession(kind: .mock, bank: [q, q]).questions.count, 1)
    }
}
