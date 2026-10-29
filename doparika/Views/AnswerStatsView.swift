import SwiftUI
import Charts

/// Stacked bars per field: correct + wrong = every answer given. Sits under the collection list.
struct AnswerStatsView: View {
    let stats: [SubjectStat]
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .caption) private var chartHeight: CGFloat = 120

    private var correct: Int { stats.reduce(0) { $0 + $1.correct } }
    private var total: Int { stats.reduce(0) { $0 + $1.total } }
    private var rate: Int { total == 0 ? 0 : Int((Double(correct) / Double(total) * 100).rounded()) }

    var body: some View {
        VStack(spacing: 6) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    title
                    totalLabel
                    rateLabel
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        title
                        Spacer()
                        totalLabel
                        rateLabel
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        title
                        HStack { totalLabel; rateLabel }
                    }
                }
            }
            if total == 0 {
                Text("問題に答えると、ここに棒グラフが育ちます")
                    .font(.mplus(.caption, .bold)).foregroundStyle(Theme.ink.opacity(0.6))
                    .frame(maxWidth: .infinity, minHeight: 90)
            } else if typeSize.isAccessibilitySize {
                // Axis and legend text would consume a fixed chart's plot area at large sizes.
                // Keep the same information readable as counts and proportional bars instead.
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(stats) { s in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(SubjectStat.label(s.subject)).font(.mplus(.headline, .bold))
                            Text("正解 \(s.correct)回").font(.mplus(.body))
                            Text("不正解 \(s.wrong)回").font(.mplus(.body))
                            if s.total > 0 {
                                GeometryReader { g in
                                    HStack(spacing: 0) {
                                        Theme.ember.frame(width: g.size.width * CGFloat(s.correct) / CGFloat(s.total))
                                        Theme.ink.opacity(0.35)
                                    }
                                }
                                .frame(height: 8)
                                .clipShape(Capsule())
                                .accessibilityHidden(true)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Chart {
                    ForEach(stats) { s in
                        BarMark(x: .value("分野", SubjectStat.label(s.subject)), y: .value("回数", s.correct))
                            .foregroundStyle(by: .value("結果", "正解"))
                        BarMark(x: .value("分野", SubjectStat.label(s.subject)), y: .value("回数", s.wrong))
                            .foregroundStyle(by: .value("結果", "不正解"))
                    }
                }
                .chartForegroundStyleScale(["正解": Theme.ember, "不正解": Theme.ink.opacity(0.35)])
                .chartLegend(position: .top, alignment: .trailing)
                .chartYAxis { AxisMarks(position: .leading) { _ in AxisGridLine(); AxisValueLabel().font(.mplus(.caption2, .bold)) } }
                .chartXAxis { AxisMarks { _ in AxisValueLabel().font(.mplus(.caption, .bold)) } }
                .frame(height: chartHeight)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Theme.parchment.shadow(.drop(color: .black.opacity(0.15), radius: 4, y: -2)))
        .environment(\.colorScheme, .light)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("これまでの回答 \(total)問、正解率 \(rate)パーセント。" + stats.map {
            "\(SubjectStat.label($0.subject)) 正解\($0.correct) 不正解\($0.wrong)" }.joined(separator: "、"))
        .accessibilityIdentifier("answer-stats")
    }

    private var title: some View { Text("これまでの回答").font(.mplus(.footnote, .black)) }
    private var totalLabel: some View { Text("\(total)問").font(.mplus(.headline, .black)) }
    private var rateLabel: some View {
        Text("正解率 \(rate)%").font(.mplus(.caption, .bold)).foregroundStyle(Theme.ink.opacity(0.7))
    }
}
