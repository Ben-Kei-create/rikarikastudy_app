import XCTest
import UIKit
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
    func testRetryKeepsOnlyMissedQuestionsAndNarrowsAfterEachPass() {
        let start = Date(timeIntervalSince1970: 1)
        var mock = StudySession(kind: .mock, bank: bank(), now: start)
        XCTAssertNil(mock.retry())
        mock.answer("a", at: start)
        mock.next(at: start)
        mock.answer("b", at: start)
        mock.expire(at: start.addingTimeInterval(900))
        let expected = Set(mock.review.map(\.id))
        guard var retry = mock.retry() else { return XCTFail("Retry missing") }
        XCTAssertEqual(retry.kind, .retry)
        XCTAssertNil(retry.deadline)
        XCTAssertEqual(Set(retry.questions.map(\.id)), expected)
        XCTAssertEqual(retry.questions.count, 19)
        XCTAssertTrue(retry.answers.isEmpty)
        let missed = retry.questions[0].id
        for i in retry.questions.indices {
            retry.answer(i == 0 ? "b" : "a")
            retry.next()
        }
        XCTAssertTrue(retry.finished)
        guard var final = retry.retry() else { return XCTFail("Retry missing") }
        XCTAssertEqual(final.questions.map(\.id), [missed])
        final.answer("a")
        final.next()
        XCTAssertTrue(final.finished)
        XCTAssertNil(final.retry())
    }

    func testCuratedQuestionArtworkAssetsAndFallback() {
        let ids = ["00002", "00007", "00008", "00009", "00015", "00024"]
        let repo = QuestionRepository()
        XCTAssertGreaterThanOrEqual(QuestionArtwork.catalog.count, ids.count)
        for (id, artwork) in QuestionArtwork.catalog {
            XCTAssertEqual(artwork.id, id)
            XCTAssertNotNil(repo.question(id: id), "Unknown question ID: \(id)")
            XCTAssertNil(repo.question(id: id)?.figure, "Native figure conflict: \(id)")
            XCTAssertFalse(artwork.accessibilityDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        // Spot-check the established six assets; the filesystem CI verifies every registered
        // file. Do not decode and cache thousands of UIImages in a single simulator test.
        for id in ids {
            guard let artwork = QuestionArtwork.forQuestion(id) else {
                XCTFail("Missing artwork metadata: \(id)")
                continue
            }
            XCTAssertEqual(artwork.assetName, "question_\(id)")
            XCTAssertFalse(artwork.accessibilityDescription.isEmpty)
            XCTAssertNotNil(UIImage(named: artwork.assetName), "Missing bundled artwork: \(id)")
        }
        XCTAssertNil(QuestionArtwork.forQuestion("99999"))
        XCTAssertFalse(QuestionMediaView.hasMedia(bank()[0]))
    }

    func testArtworkCatalogRejectsAmbiguousAndEmptyMetadata() {
        let valid = QuestionArtwork(id: "00001", accessibilityDescription: "図の説明")
        let duplicate = QuestionArtwork(id: "00001", accessibilityDescription: "別の説明")
        let empty = QuestionArtwork(id: "00002", accessibilityDescription: "  ")
        let invalid = QuestionArtwork(id: "../bad", accessibilityDescription: "説明")
        XCTAssertEqual(QuestionArtwork.validatedCatalog([valid]), ["00001": valid])
        XCTAssertTrue(QuestionArtwork.validatedCatalog([valid, duplicate, empty, invalid]).isEmpty)
    }

    func testEmptyAndDuplicateBanks() {
        XCTAssertTrue(StudySession(kind: .mock, bank: []).finished)
        let q = bank()[0]
        XCTAssertEqual(StudySession(kind: .mock, bank: [q, q]).questions.count, 1)
    }
}
