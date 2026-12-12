import SwiftUI

struct CollectionView: View {
    let model: AppModel
    @State private var stage: Stage = .mountain
    @State private var filter: CollectionFilter = .all
    @State private var missedIDs: Set<String> = []
    @State private var stats: [SubjectStat] = []
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showStats = false

    init(model: AppModel) {
        self.model = model
        _stage = State(initialValue: model.currentStage)
    }

    var body: some View {
        let rows = CollectionService.rows(for: stage, questions: model.repository.questions,
                                          unlockedIDs: model.unlockedIDs)
        let visible = filter.apply(to: rows, missedIDs: missedIDs)
        VStack(spacing: 0) {
            // With only the Earth stage (release 1) there is nothing to switch between.
            if FeatureFlags.availableStages.count > 1 {
                Picker("ステージ", selection: $stage) {
                    ForEach(FeatureFlags.availableStages, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .environment(\.colorScheme, .light)
                .padding(.horizontal)
                .padding(.top, 8)
            }
            HStack {
                Menu {
                    Picker("表示する問題", selection: $filter) {
                        ForEach(CollectionFilter.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                } label: {
                    Label(filter.rawValue, systemImage: "line.3.horizontal.decrease.circle")
                        .frame(minHeight: 44)
                }
                .accessibilityHint("表示する問題を絞り込みます")
                Spacer()
                Text("\(visible.count)問").monospacedDigit()
            }
            .font(.mplus(.subheadline, .bold))
            .padding(.horizontal)
            List(visible) { row in
                if let q = row.question {
                    NavigationLink {
                        CollectionDetailView(question: q)
                    } label: { rowLabel(id: q.id, text: q.question) }
                    .listRowBackground(Color.clear)
                } else {
                    rowLabel(id: String(row.id.prefix(5)), text: "????").foregroundStyle(Theme.ink.opacity(0.45)).listRowBackground(Color.clear)
                }
            }
            .overlay {
                if visible.isEmpty {
                    Text(filter == .missed
                         ? "このステージには前回まちがえた問題がありません"
                         : "このステージで問題に答えると、ここに表示されます")
                        .font(.mplus(.body, .bold))
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            if typeSize.isAccessibilitySize {
                Button("回答の集計を見る") { showStats = true }
                    .font(.mplus(.headline, .bold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(12)
                    .background(Theme.parchment)
                    .accessibilityIdentifier("open-answer-stats")
            } else {
                AnswerStatsView(stats: stats)
            }
        }
        .onAppear {
            stats = model.subjectStats()
            missedIDs = model.missedQuestionIDs()
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.parchment.ignoresSafeArea())
        .navigationTitle("コレクション")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
        .sheet(isPresented: $showStats) {
            NavigationStack {
                ScrollView { AnswerStatsView(stats: model.subjectStats()).padding(.vertical) }
                    .background(Theme.parchment.ignoresSafeArea())
                    .navigationTitle("回答の集計")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("とじる") { showStats = false }
                        }
                    }
            }
            .presentationDetents([.large])
            .preferredColorScheme(.light)
        }
    }

    private func rowLabel(id: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(id).font(.mplus(.footnote, .bold))
            Text(text).font(.mplus(.footnote, .bold)).lineLimit(1).truncationMode(.tail)
        }
        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
    }
}

struct CollectionDetailView: View {
    let question: Question

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("No.\(question.id)").font(.mplus(.subheadline, .bold))
                Text(question.question).font(.mplus(.title3, .bold))
                if let figure = question.figure { FigureView(figure: figure) }
                Divider()
                section("正解", question.correctText)
                if !question.explanation.isEmpty { section("解説", question.explanation) }
            }
            .foregroundStyle(Theme.ink)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.parchment.ignoresSafeArea())
        .navigationTitle("問題詳細")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    private func section(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.mplus(.caption, .bold)).foregroundStyle(.secondary)
            Text(body).font(.mplus(.body, .bold))
        }
    }
}
