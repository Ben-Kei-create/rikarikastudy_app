import Foundation

/// Builds a session: a few review questions (only ones still answered wrong), the rest random unseen ones.
/// Prefer unseen items while the stage has enough left.
struct QuestionSelector {
    /// Smallest session; the longest (Lv.81+) is 30.
    static let sessionSize = 10
    /// Cap targeted review while there are enough unseen questions.
    static let maxReviewShare = 0.3
    /// When a stage has to borrow questions from earlier stages, at least this share of the session still
    /// comes from the stage itself (new ones first, then its own oldest-answered ones).
    static let minStageShare = 0.7

    struct History {
        let questionID: String
        let wrongCount: Int
        let lastCorrect: Bool
        let lastWrongAt: Date?
        let lastWrongLevel: Int
        let lastAnsweredAt: Date
        var correctCount: Int = 0
    }

    /// `all` is the stage being played. `fallback` (questions of earlier stages) is only used once the
    /// stage's own unanswered questions run out, so a stage with a small question bank stays fully playable.
    static func select(all: [Question], history: [History], currentLevel: Int,
                       size: Int = sessionSize, fallback: [Question] = []) -> [Question] {
        let ownIDs = Set(all.map(\.id))
        let pool = all + fallback.filter { f in !ownIDs.contains(f.id) }
        let byID = Dictionary(uniqueKeysWithValues: pool.map { ($0.id, $0) })
        let answered = history.filter { byID[$0.questionID] != nil }
        let answeredIDs = Set(answered.map(\.questionID))
        // New questions are drawn at random from everything not yet answered (not in ID order);
        // the stage's own questions come before any fallback ones.
        let unseen = all.filter { !answeredIDs.contains($0.id) }.shuffled()
            + fallback.filter { f in !answeredIDs.contains(f.id) && !ownIDs.contains(f.id) }.shuffled()

        let cap = max(1, Int(Double(size) * maxReviewShare))
        let wrong = answered.filter { $0.wrongCount > 0 && !$0.lastCorrect }

        // Use actual attempts, including successful retries. A single miss is too little
        // evidence to reserve slots, but is still eligible for ordinary review.
        let counts = Dictionary(uniqueKeysWithValues: answered.map {
            ($0.questionID, (correct: $0.correctCount, wrong: $0.wrongCount))
        })
        let subjects = Set(wrong.compactMap { byID[$0.questionID]?.subject })
        let focus = CollectionService.subjectStats(questions: Array(byID.values), counts: counts)
            .filter { $0.total >= 3 && subjects.contains($0.subject) }
            .min { Double($0.correct) / Double($0.total) < Double($1.correct) / Double($1.total) }

        let ordered = wrong.sorted { a, b in
            let previous = currentLevel - 1
            if (a.lastWrongLevel == previous) != (b.lastWrongLevel == previous) {
                return a.lastWrongLevel == previous
            }
            if a.wrongCount != b.wrongCount { return a.wrongCount > b.wrongCount }
            return a.lastAnsweredAt < b.lastAnsweredAt
        }
        var ranked: [String] = []
        if let focus {
            ranked = ordered.filter { byID[$0.questionID]?.subject == focus.subject }
                .prefix((cap + 1) / 2).map(\.questionID)
        }
        let reserved = Set(ranked)
        ranked += ordered.map(\.questionID).filter { !reserved.contains($0) }
        ranked += answered.filter { $0.lastCorrect }.sorted { $0.lastAnsweredAt < $1.lastAnsweredAt }.map(\.questionID)

        // Everything is answered: the review picks are the whole session, so the stage's own share is
        // enforced here (own questions first, then the rest by priority).
        if unseen.isEmpty, !fallback.isEmpty {
            let shareN = Int((Double(size) * minStageShare).rounded(.up))
            let own = ranked.filter { ownIDs.contains($0) }.prefix(shareN)
            let ownSet = Set(own)
            ranked = Array(own) + ranked.filter { !ownSet.contains($0) }
        }

        let reviewCount = unseen.isEmpty ? min(ranked.count, size)
                                         : min(wrong.count, cap)
        var picked: [Question] = ranked.prefix(reviewCount).compactMap { byID[$0] }
        // Delay siblings of a review or another new exercise, without reducing
        // session length when only similar exercises are left.
        func varied(_ candidates: [Question], after selected: [Question]) -> [Question] {
            var groups = Set(selected.compactMap(\.practiceGroup))
            var first: [Question] = []
            var later: [Question] = []
            for q in candidates {
                if let group = q.practiceGroup, !groups.insert(group).inserted {
                    later.append(q)
                } else {
                    first.append(q)
                }
            }
            return first + later
        }
        // 1. The stage's own new questions come first.
        let ownUnseen = unseen.filter { ownIDs.contains($0.id) }
        picked += varied(ownUnseen, after: picked).prefix(size - picked.count)
        // 2. Its bank is running out: keep the stage share up with its own oldest-answered questions
        //    (spaced review) instead of letting borrowed questions take over the whole session.
        if !fallback.isEmpty, picked.count < size {
            let share = Int((Double(size) * minStageShare).rounded(.up))
            let have = Set(picked.map(\.id))
            let ownInPicked = picked.filter { ownIDs.contains($0.id) }.count
            let short = min(max(0, share - ownInPicked), size - picked.count)
            if short > 0 {
                let oldest = answered.filter { ownIDs.contains($0.questionID) && !have.contains($0.questionID) }
                    .sorted { $0.lastAnsweredAt < $1.lastAnsweredAt }
                picked += oldest.prefix(short).compactMap { byID[$0.questionID] }
            }
        }
        // 3. Borrowed (earlier-stage) new questions fill the rest.
        if picked.count < size {
            let have = Set(picked.map(\.id))
            let borrowed = unseen.filter { !ownIDs.contains($0.id) && !have.contains($0.id) }
            picked += varied(borrowed, after: picked).prefix(size - picked.count)
        }
        // Not enough unseen: top up with remaining review questions.
        if picked.count < size {
            let have = Set(picked.map(\.id))
            picked += ranked.compactMap { byID[$0] }.filter { !have.contains($0.id) }.prefix(size - picked.count)
        }
        return picked.shuffled()
    }
}
