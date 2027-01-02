import Foundation

enum StudySubject: String, CaseIterable, Identifiable {
    case physics, chemistry, biology, earth
    var id: String { rawValue }
    var title: String {
        switch self {
        case .physics: "物理"
        case .chemistry: "化学"
        case .biology: "生物"
        case .earth: "地学"
        }
    }
    var icon: String {
        switch self {
        case .physics: "bolt.fill"
        case .chemistry: "flask.fill"
        case .biology: "leaf.fill"
        case .earth: "globe.asia.australia.fill"
        }
    }
}

enum StudyKind: Equatable {
    case drill(StudySubject)
    case mock
    case retry
    var title: String {
        switch self {
        case .drill(let subject): "\(subject.title)特訓"
        case .mock: "入試ミニ模試"
        case .retry: "まちがい再挑戦"
        }
    }
    var isMock: Bool { self == .mock }
}

/// Independent practice: no writes to PlayerProgress or QuestionRecord.
struct StudySession {
    let kind: StudyKind
    let questions: [Question]
    let deadline: Date?
    private(set) var answers: [String: String] = [:]
    private(set) var index = 0
    private(set) var finished = false

    init(kind: StudyKind, bank: [Question], now: Date = .now) {
        self.kind = kind
        // Deduplicate by ID and filter invalid source entries even if the caller supplies an arbitrary bank.
        var seen = Set<String>()
        let valid = bank.filter { $0.isValid && seen.insert($0.id).inserted }
        switch kind {
        case .drill(let subject):
            questions = Array(valid.filter { $0.subject == subject.rawValue }.shuffled().prefix(10))
            deadline = nil
        case .mock:
            // Exactly 5 from each of the four domains when enough are available.
            let initial = StudySubject.allCases.flatMap { subject in
                Array(valid.filter { $0.subject == subject.rawValue }.shuffled().prefix(5))
            }
            let used = Set(initial.map(\.id))
            let rest = valid.filter { !used.contains($0.id) }.shuffled()
            questions = (initial + Array(rest.prefix(max(0, 20 - initial.count)))).shuffled()
            deadline = now.addingTimeInterval(15 * 60)
        case .retry:
            questions = valid.shuffled()
            deadline = nil
        }
        finished = questions.isEmpty
    }

    var current: Question? { questions.indices.contains(index) ? questions[index] : nil }
    var correctCount: Int { questions.filter { answers[$0.id] == $0.correctChoiceId }.count }
    var review: [Question] { questions.filter { answers[$0.id] != $0.correctChoiceId } }
    /// Retry only missed or unanswered questions; no timer or persistent progress changes.
    func retry() -> StudySession? {
        guard finished, !review.isEmpty else { return nil }
        return StudySession(kind: .retry, bank: review)
    }
    func remaining(at now: Date) -> Int {
        guard let deadline else { return 0 }
        return max(0, Int(ceil(deadline.timeIntervalSince(now))))
    }
    mutating func expire(at now: Date) {
        if let deadline, now >= deadline { finished = true }
    }
    mutating func answer(_ id: String, at now: Date = .now) {
        expire(at: now)
        guard !finished, let q = current, answers[q.id] == nil,
              q.choices.contains(where: { $0.id == id }) else { return }
        answers[q.id] = id
    }
    mutating func next(at now: Date = .now) {
        expire(at: now)
        guard !finished, let q = current, answers[q.id] != nil else { return }
        if index + 1 == questions.count { finished = true } else { index += 1 }
    }
}
