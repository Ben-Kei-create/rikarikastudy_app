import SwiftUI
import UIKit

/// Curated illustrations, never a substitute for the native data-driven diagrams.
/// A missing image is intentionally treated as no illustration, so partial art packs
/// and older question banks remain valid.
struct QuestionArtwork: Decodable, Equatable {
    let id: String
    let accessibilityDescription: String
    var assetName: String { "question_\(id)" }

    /// Decode once, then perform O(1) lookups; each illustration is loaded only when shown.
    static let catalog: [String: Self] = {
        guard let url = Bundle.main.url(forResource: "question_artwork", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([Self].self, from: data) else { return [:] }
        return validatedCatalog(records)
    }()

    static func validatedCatalog(_ records: [Self]) -> [String: Self] {
        var catalog: [String: Self] = [:]
        var seen = Set<String>()
        var duplicates = Set<String>()
        for record in records {
            guard record.id.range(of: "^[0-9]{5}$", options: .regularExpression) != nil,
                  !record.accessibilityDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
            if seen.insert(record.id).inserted { catalog[record.id] = record }
            else { duplicates.insert(record.id) }
        }
        for id in duplicates { catalog.removeValue(forKey: id) }
        return catalog
    }

    static func forQuestion(_ id: String) -> Self? { catalog[id] }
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
