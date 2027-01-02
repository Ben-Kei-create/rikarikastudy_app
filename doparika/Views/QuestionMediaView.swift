import SwiftUI
import UIKit

/// Curated illustrations, never a substitute for the native data-driven diagrams.
/// A missing image is intentionally treated as no illustration, so partial art packs
/// and older question banks remain valid.
struct QuestionArtwork: Equatable {
    let assetName: String
    let accessibilityDescription: String

    static func forQuestion(_ id: String) -> Self? {
        let description: String
        switch id {
        case "00002": description = "火山の断面。山の地下に、赤く光る溶けた岩石が描かれている。"
        case "00007": description = "丸いエンドウの種子と、しわのあるエンドウの種子が並んでいる。"
        case "00008": description = "平らな台の上にある直方体を、手で上から押している。"
        case "00009": description = "ふたの閉じた透明な容器に、液体と気泡が見える。"
        case "00015": description = "小腸の内壁の拡大図。指のような細かな突起が並んでいる。"
        case "00024": description = "糸でつるされた振り子。おもりは最も低い位置にあり、左右に弧を描く軌跡がある。"
        default: return nil
        }
        return Self(assetName: "question_\(id)", accessibilityDescription: description)
    }
}

/// Shared by the timed quiz, independent study, mock exam, retry, and explanations.
struct QuestionMediaView: View {
    let question: Question
    var timed = false
    @State private var isExpanded = false

    static func hasMedia(_ question: Question) -> Bool {
        if question.figure != nil { return true }
        guard let artwork = QuestionArtwork.forQuestion(question.id) else { return false }
        return UIImage(named: artwork.assetName) != nil
    }

    var body: some View {
        if let figure = question.figure {
            FigureView(figure: figure)
        } else if let artwork = QuestionArtwork.forQuestion(question.id),
                  let image = UIImage(named: artwork.assetName) {
            Button {
                isExpanded = true
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 136)
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(9)
                        .foregroundStyle(Theme.ink)
                        .background(Theme.parchment, in: Circle())
                        .padding(5)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("参考図。\(artwork.accessibilityDescription)")
            .accessibilityHint("ダブルタップで拡大")
            .accessibilityIdentifier("question-art-\(question.id)")
            .sheet(isPresented: $isExpanded) {
                QuestionArtworkDetail(image: image, artwork: artwork, timed: timed)
                    .presentationDetents([.large])
            }
        }
    }
}

private struct QuestionArtworkDetail: View {
    @Environment(\.dismiss) private var dismiss
    @State private var zoom = false
    let image: UIImage
    let artwork: QuestionArtwork
    let timed: Bool

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                ScrollView([.horizontal, .vertical]) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: max(1, geo.size.width - 24) * (zoom ? 2 : 1),
                               height: max(1, geo.size.height - 24) * (zoom ? 2 : 1))
                        .padding(12)
                        .accessibilityLabel(artwork.accessibilityDescription)
                }
                .background(Theme.parchment)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 4) {
                    if timed {
                        Text("制限時間中は、拡大しても時間が進みます。")
                            .font(.mplus(.footnote))
                    }
                    Button(zoom ? "全体を表示" : "2倍に拡大") { zoom.toggle() }
                        .buttonStyle(PrimaryButtonStyle())
                }
                .foregroundStyle(Theme.ink)
                .padding(12)
                .background(Theme.parchment)
            }
            .navigationTitle("参考図")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}
