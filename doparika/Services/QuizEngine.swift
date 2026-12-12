import Foundation
import Observation

enum QuizPhase: Equatable {
    case answering
    case resolved(Resolution)
    case finished
}

enum Resolution: Equatable {
    case correct(choiceID: String)
    case wrong(chosenID: String)
    case timeout
}

/// Pure game-state machine: no UI, no persistence. Time is injected via `tick(dt)`.
/// All transitions are guarded by `phase`, so double-taps and timeout/answer races resolve once.
@MainActor
@Observable
final class QuizEngine {
    nonisolated static let timeLimit: Double = 15
    nonisolated static let xpPerCorrect = 20

    let questions: [Question]
    private(set) var index = 0
    private(set) var phase: QuizPhase = .answering
    private(set) var remaining: Double = QuizEngine.timeLimit
    private(set) var mistakes: [Question] = []
    private(set) var correctCount = 0
    private(set) var earnedXP = 0
    private(set) var lastXPGain = 0
    /// Consecutive correct answers right now; any wrong answer or time-out resets it to 0.
    private(set) var combo = 0
    /// Longest streak of this run.
    private(set) var maxCombo = 0
    /// XP per correct answer in this run (half of the normal amount when replaying an earlier stage).
    let xpPerCorrectAnswer: Int

    /// Called exactly once per question when it resolves.
    @ObservationIgnored var onResolved: ((Question, Resolution) -> Void)?

    init(questions: [Question], xpPerCorrect: Int = QuizEngine.xpPerCorrect) {
        self.questions = questions
        self.xpPerCorrectAnswer = xpPerCorrect
    }

    var current: Question { questions[index] }
    var total: Int { questions.count }
    var isLast: Bool { index >= questions.count - 1 }

    func answer(choiceID: String) {
        guard phase == .answering, current.choices.contains(where: { $0.id == choiceID }) else { return }
        resolve(choiceID == current.correctChoiceId
                ? .correct(choiceID: choiceID) : .wrong(chosenID: choiceID))
    }

    func tick(_ dt: Double) {
        guard phase == .answering else { return }
        remaining = max(0, remaining - dt)
        if remaining <= 0 { resolve(.timeout) }
    }

    func next() {
        guard case .resolved = phase else { return }
        if isLast { phase = .finished; return }
        index += 1
        remaining = Self.timeLimit
        lastXPGain = 0
        phase = .answering
    }

    private func resolve(_ r: Resolution) {
        guard phase == .answering else { return }
        phase = .resolved(r)
        if case .correct = r {
            correctCount += 1
            combo += 1
            maxCombo = max(maxCombo, combo)
            lastXPGain = xpPerCorrectAnswer
            earnedXP += xpPerCorrectAnswer
        } else {
            mistakes.append(current)
            lastXPGain = 0
            combo = 0
        }
        onResolved?(current, r)
    }
}
