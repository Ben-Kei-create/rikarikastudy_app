import SwiftUI

struct ResultView: View {
    let model: AppModel
    let engine: QuizEngine
    /// Level before this run; a stage whose first level lies in (startLevel, current level] just opened.
    var startLevel: Int = 1
    let newAwards: [AppModel.Achievement]
    let recoveredCount: Int
    let onRestart: () -> Void
    let onHome: () -> Void
    /// Starts a run in another stage (used by the "go to the new stage" button).
    var onStartStage: (Stage) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showReview = false
    @State private var shown = false
    @State private var spaceCleared = false
    @State private var seaCleared = false

    /// A stage that opened because of this run (e.g. space at Lv.31).
    private var newlyOpenedStage: Stage? {
        model.unlockedStages.first {
            let first = $0.config.levels.lowerBound
            return first > 1 && first > startLevel && first <= model.levelInfo.level
        }
    }

    private func stageUnlockBanner(_ stage: Stage) -> some View {
        VStack(spacing: 4) {
            Image(stage == .sky ? "stage_space_title" : "stage_deepsea_title")
                .resizable().scaledToFit().frame(height: 70)
            Text("\(stage.title)ステージが解放されました！")
                .font(.mplus(.subheadline, .black)).foregroundStyle(.white).shadow(color: .black, radius: 3)
            Text("ホームのステージ一覧から選べます").font(.mplus(.caption, .bold)).foregroundStyle(.white.opacity(0.9))
                .shadow(color: .black, radius: 3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(LinearGradient(colors: [Color.indigo, stage == .sky ? Color.purple : Color.blue],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.ember, lineWidth: 2))
        .shadow(color: Theme.ember.opacity(0.45), radius: 10)
        .offset(y: animate && !shown ? 24 : 0)
        .scaleEffect(animate && !shown ? 0.6 : 1).opacity(animate && !shown ? 0 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stage.title)ステージが解放されました。ホームのステージ一覧から選べます。")
        .accessibilityIdentifier("stage-unlocked")
    }

    private var animate: Bool { AppSettings.shared.effectsEnabled && !reduceMotion }

    var body: some View {
        let info = model.levelInfo
        let perfect = engine.correctCount == engine.total
        let rank = ResultRank.rank(correct: engine.correctCount, total: engine.total)
        ScrollView {
        VStack(spacing: 14) {
            if perfect {
                // The trophy artwork already says "全問正解!".
                Image("result_perfect").resizable().scaledToFit().frame(maxHeight: 150)
                    .accessibilityLabel("全問正解")
            } else {
                Text("\(engine.total)問終了!")
                    .font(.mplus(fixed: 34, .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black, radius: 4)
            }
            VStack(spacing: 2) {
                Text("RANK").font(.mplus(.caption, .heavy)).foregroundStyle(.white.opacity(0.9)).shadow(color: .black, radius: 3)
                Image(rank.imageName).resizable().scaledToFit().frame(height: 120)
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
                    .scaleEffect(animate && !shown ? 0.3 : 1)
                    .rotationEffect(.degrees(animate && !shown ? -25 : 0))
                    .opacity(animate && !shown ? 0 : 1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("ランク \(rank.letter)")
            .accessibilityIdentifier("rank")
            if spaceCleared && !seaCleared {
                VStack(spacing: 4) {
                    Text("宇宙ステージ クリア！").font(.mplus(.title3, .black)).foregroundStyle(.white)
                        .shadow(color: .black, radius: 3)
                    Text("Lv.\(AppModel.spaceClearLevel) 到達。宇宙の果てにたどり着きました！")
                        .font(.mplus(.caption, .bold)).foregroundStyle(.white.opacity(0.9)).shadow(color: .black, radius: 3)
                }
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("space-clear")
            }
            if seaCleared {
                VStack(spacing: 4) {
                    Text("深海ステージ クリア！").font(.mplus(.title3, .black)).foregroundStyle(.white)
                    Text("Lv.\(AppModel.seaClearLevel) 到達。地球・宇宙・深海を踏破しました！")
                        .font(.mplus(.caption, .bold)).foregroundStyle(.white.opacity(0.9))
                    Text("これからも、好きなステージで学習を続けられます。")
                        .font(.mplus(.caption)).foregroundStyle(.white.opacity(0.9))
                }
                .shadow(color: .black, radius: 3)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("sea-clear")
            }
            if info.level > startLevel {
                Label("レベルアップ！ Lv.\(startLevel) → \(info.level)", systemImage: "sparkles")
                    .font(.mplus(.headline, .black))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Theme.ember, in: Capsule())
                    .scaleEffect(animate && !shown ? 0.5 : 1)
                    .opacity(animate && !shown ? 0 : 1)
                    .accessibilityIdentifier("level-up")
            }
            if let stage = newlyOpenedStage {
                stageUnlockBanner(stage)
                // Right under the announcement, so it is visible without scrolling: straight into the new
                // stage. Replaying the old one is the quieter choice at the bottom.
                Button("\(stage.title)へ進む") { model.presentAdIfDue { onStartStage(stage) } }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(model.adInFlight)
                    .accessibilityIdentifier("go-new-stage")
            }
            VStack(spacing: 12) {
                Text("正答率 \(engine.correctCount * 100 / max(1, engine.total))%")
                    .font(.mplus(.headline, .bold))
                Text("\(engine.correctCount) / \(engine.total)")
                    .font(.mplus(fixed: 52, .black))
                if recoveredCount > 0 {
                    Label("前回まちがえた問題に \(recoveredCount) 問正解！", systemImage: "star.circle.fill")
                        .font(.mplus(.subheadline, .black))
                        .foregroundStyle(Theme.goodDark)
                        .multilineTextAlignment(.center)
                        .scaleEffect(animate && !shown ? 0.8 : 1)
                        .accessibilityIdentifier("review-result")
                }
                Divider()
                Text("獲得XP").font(.mplus(.caption, .bold))
                Text("+\(engine.earnedXP)").font(.mplus(fixed: 30, .black))
                    .foregroundStyle(Theme.emberDark)
                HStack {
                    Text("最大コンボ").font(.mplus(.caption, .bold))
                    Spacer()
                    Text("\(engine.maxCombo)").font(.mplus(.headline, .black))
                }
                HStack {
                    Text("現在のレベル").font(.mplus(.caption, .bold))
                    Spacer()
                    Text("Lv.\(info.level)").font(.mplus(.headline, .black))
                }
                ProgressView(value: info.fraction).tint(Theme.ember)
                Text(info.isMax ? "最高レベルです!" : "あと \(info.remaining) XP で Lv.\(info.level + 1)")
                    .font(.mplus(.footnote))
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .parchmentPanel(opacity: 0.92)
            ForEach(newAwards) { award in
                Label("実績獲得！  \(award.title)", systemImage: award.icon)
                    .font(.mplus(.headline, .black))
                    .foregroundStyle(Theme.ink)
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Theme.ember, in: RoundedRectangle(cornerRadius: 16))
            }
            if !engine.mistakes.isEmpty {
                Button {
                    showReview = true
                } label: {
                    Label("まちがえた \(engine.mistakes.count) 問を復習", systemImage: "book.fill")
                }
                .buttonStyle(PrimaryButtonStyle(tint: Theme.parchment))
                .disabled(model.adInFlight)
            }
            HStack(spacing: 12) {
                Button("もう一度挑戦") { model.presentAdIfDue(then: onRestart) }.buttonStyle(PrimaryButtonStyle())
                    .disabled(model.adInFlight)
                Button("ホームに戻る") { model.presentAdIfDue(then: onHome) }.buttonStyle(PrimaryButtonStyle(tint: Theme.parchment))
                    .disabled(model.adInFlight)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .sheet(isPresented: $showReview) {
            reviewList
        }
        .onAppear {
            if !spaceCleared { spaceCleared = model.claimSpaceClear() }
            if !seaCleared { seaCleared = model.claimSeaClear() }
            guard animate else { shown = true; return }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.25)) { shown = true }
        }
    }

    private var reviewList: some View {
        NavigationStack {
            List(engine.mistakes) { q in
                NavigationLink {
                    CollectionDetailView(question: q)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(SubjectStat.label(q.subject)).font(.mplus(.caption, .bold))
                            .foregroundStyle(Theme.emberDark)
                        Text(q.question).font(.mplus(.body, .bold))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.parchment)
            .navigationTitle("今回の復習")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("とじる") { showReview = false } }
        }
        .preferredColorScheme(.light)
    }
}
