import SwiftUI

struct StudyModeView: View {
    let questions: [Question]
    @Environment(\.scenePhase) private var scenePhase
    @State private var session: StudySession?
    @State private var now = Date.now
    @State private var confirmExit = false

    var body: some View {
        ZStack {
            Theme.night.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let run = session {
                        if run.finished { results(run) } else { play(run) }
                    } else { menu }
                }
                .padding(20)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .id("\(session?.kind.title ?? "menu")-\(session?.index ?? 0)-\(session?.finished ?? false)")
            .scrollBounceBehavior(.basedOnSize)
            .allowsHitTesting(!confirmExit)
            .accessibilityHidden(confirmExit)
            if confirmExit { exitConfirmation }
        }
        .navigationTitle(session?.kind.title ?? "分野別特訓・模試")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(session?.finished == false)
        .toolbar {
            if session?.finished == false {
                ToolbarItem(placement: .topBarLeading) {
                    Button("中断") { confirmExit = true }
                        .disabled(confirmExit)
                }
            }
        }
        .task(id: session?.deadline) {
            guard session?.deadline != nil else { return }
            while !Task.isCancelled {
                refreshClock()
                if session?.finished != false { break }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active { refreshClock() } }
        .onChange(of: session?.finished) { _, finished in
            if finished == true { confirmExit = false }
        }
    }

    private var exitConfirmation: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("この練習を終了しますか？").font(.mplus(.title2, .black))
                    Text("今回の結果は保存されません。通常プレイのXP・学習記録は変わりません。")
                        .font(.mplus(.body))
                    Button("続ける") { confirmExit = false }
                        .buttonStyle(PrimaryButtonStyle())
                        .accessibilityIdentifier("study-resume")
                    Button("終了") {
                        confirmExit = false
                        session = nil
                    }
                    .buttonStyle(PrimaryButtonStyle(tint: Theme.parchmentDark))
                    .accessibilityIdentifier("study-exit")
                }
                .parchmentPanel(opacity: 1)
                .foregroundStyle(Theme.ink)
                .padding(20)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .defaultScrollAnchor(.center)
        }
    }

    private func refreshClock() {
        now = .now
        session?.expire(at: now)
    }

    private var menu: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("苦手を、得意に。").font(.mplus(.largeTitle, .black))
            Text("時間を気にせず10問ずつ特訓。いつでも全分野に挑戦できます。")
                .font(.mplus(.body))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 12)], spacing: 12) {
                ForEach(StudySubject.allCases) { subject in
                    Button {
                        start(.drill(subject))
                    } label: {
                        VStack(spacing: 10) {
                            Image(systemName: subject.icon).font(.largeTitle)
                            Text(subject.title).font(.mplus(.title2, .heavy))
                            Text("\(min(10, questions.filter { $0.subject == subject.rawValue }.count))問")
                                .font(.mplus(.footnote))
                        }.frame(maxWidth: .infinity, minHeight: 120)
                            .parchmentPanel()
                            .foregroundStyle(Theme.ink)
                    }.buttonStyle(.plain)
                     .disabled(!questions.contains { $0.subject == subject.rawValue })
                     .accessibilityIdentifier("drill-\(subject.rawValue)")
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("入試ミニ模試").font(.mplus(.title2, .black))
                Text("4分野から最大20問・15分。正解と解説は最後に確認します。大問1を想定した練習です。")
                    .font(.mplus(.body))
                Button("模試スタート") { start(.mock) }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(questions.isEmpty)
                    .accessibilityIdentifier("mock-start")
            }.parchmentPanel().foregroundStyle(Theme.ink)
            Text("特訓・模試の成績は今回のみ表示。通常プレイのXP・解放・記録は変わりません。")
                .font(.mplus(.footnote)).foregroundStyle(.white.opacity(0.8))
        }.foregroundStyle(.white)
    }

    private func start(_ kind: StudyKind) {
        now = .now
        var bank = questions
        #if DEBUG
        // Deterministic UI QA uses real question data without changing release selection.
        if let ids = UserDefaults.standard.string(forKey: "debugStudyQuestionIDs") {
            let requested = Set(ids.split(separator: ",").map(String.init))
            let selected = questions.filter { requested.contains($0.id) }
            if !selected.isEmpty { bank = selected }
        }
        #endif
        session = StudySession(kind: kind, bank: bank, now: now)
    }

    private func play(_ run: StudySession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("第\(run.index + 1)問 / \(run.questions.count)問")
                    .font(.mplus(.headline, .heavy))
                Spacer()
                if run.kind.isMock {
                    let left = run.remaining(at: now)
                    Text(String(format: "%02d:%02d", left / 60, left % 60))
                        .monospacedDigit().font(.mplus(.title2, .heavy))
                        .foregroundStyle(left <= 60 ? Theme.bad : Theme.ember)
                        .accessibilityLabel("残り\(left)秒")
                }
            }.foregroundStyle(.white)
            ProgressView(value: Double(run.answers.count), total: Double(max(1, run.questions.count)))
                .tint(Theme.ember)
            if let q = run.current {
                VStack(alignment: .leading, spacing: 14) {
                    Text(q.question).font(.mplus(.title3, .heavy))
                    QuestionMediaView(question: q, timed: run.kind.isMock)
                    ForEach(q.choices) { choice in
                        let picked = run.answers[q.id] == choice.id
                        Button { session?.answer(choice.id) } label: {
                            HStack {
                                Text(choice.text).multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                if picked { Image(systemName: "checkmark.circle.fill") }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(picked ? Theme.ember : Theme.parchmentDark,
                                        in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(Theme.ink)
                        }.buttonStyle(.plain).disabled(run.answers[q.id] != nil)
                            .accessibilityIdentifier("study-choice-\(choice.id)")
                    }
                    if let choice = run.answers[q.id] {
                        if !run.kind.isMock {
                            Text(choice == q.correctChoiceId ? "正解！" : "正解：\(q.correctText)")
                                .font(.mplus(.headline, .heavy))
                                .foregroundStyle(choice == q.correctChoiceId ? Theme.goodDark : Theme.badDark)
                            Text(q.explanation).font(.mplus(.body))
                        }
                        Button(run.index + 1 == run.questions.count ? "結果を見る" : "次の問題へ") {
                            session?.next()
                        }.buttonStyle(PrimaryButtonStyle())
                    }
                }.parchmentPanel().foregroundStyle(Theme.ink)
            }
        }
    }

    private func results(_ run: StudySession) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("結果").font(.mplus(.largeTitle, .black)).foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 14) {
                Text("\(run.correctCount) / \(run.questions.count) 問正解")
                    .font(.mplus(.title, .black))
                Text("回答済み \(run.answers.count)問・未回答 \(run.questions.count - run.answers.count)問")
                    .font(.mplus(.subheadline))
                ForEach(StudySubject.allCases) { subject in
                    let qs = run.questions.filter { $0.subject == subject.rawValue }
                    if !qs.isEmpty {
                        let correct = qs.filter { run.answers[$0.id] == $0.correctChoiceId }.count
                        HStack {
                            Text(subject.title)
                            Spacer()
                            Text("\(correct) / \(qs.count)").monospacedDigit()
                        }
                        ProgressView(value: Double(correct), total: Double(qs.count)).tint(Theme.emberDark)
                    }
                }
            }.parchmentPanel().foregroundStyle(Theme.ink)
            if !run.review.isEmpty {
                Button("まちがい・未回答 \(run.review.count)問を再挑戦") {
                    session = run.retry()
                }.buttonStyle(PrimaryButtonStyle())
                    .accessibilityIdentifier("study-retry")
                Text("時間制限なしで、解けなかった問題だけを解き直します。")
                    .font(.mplus(.footnote)).foregroundStyle(.white.opacity(0.8))
                Text("まちがい・未回答のおさらい").font(.mplus(.headline, .heavy)).foregroundStyle(.white)
                ForEach(run.review) { q in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(q.question).font(.mplus(.headline, .heavy))
                        QuestionMediaView(question: q)
                        Text("正解：\(q.correctText)").foregroundStyle(Theme.goodDark)
                        Text(q.explanation)
                    }.parchmentPanel().foregroundStyle(Theme.ink)
                }
            }
            if run.kind != .retry {
                Button("もう一度") { start(run.kind) }.buttonStyle(PrimaryButtonStyle())
            }
            Button("特訓・模試の一覧") { session = nil }.buttonStyle(PrimaryButtonStyle(tint: Theme.parchment))
        }
    }
}
