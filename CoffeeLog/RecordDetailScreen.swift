import SwiftData
import SwiftUI

/// 詳細画面。写真があれば上部に大きく出し、入力済みの項目だけを並べる
struct RecordDetailScreen: View {
    let record: CoffeeRecord

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var edits = false
    @State private var confirmsDelete = false

    var body: some View {
        let photo = record.photo.flatMap(UIImage.init(data:))
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let photo {
                    Color.clear
                        .frame(height: 360)
                        .overlay {
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFill()
                                .accessibilityIgnoresInvertColors()
                        }
                        .overlay(alignment: .top) {
                            // 時刻や電池の表示が写真に埋もれないよう、上端だけ背景色をなじませる。
                            // ステータスバーの文字はライトで黒・ダークで白なので、背景色ならどちらでも差が付く
                            LinearGradient(colors: [.coffeeBackground.opacity(0.6), .coffeeBackground.opacity(0)],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(height: 100)
                                .accessibilityHidden(true)
                        }
                        .clipped()
                        .accessibilityLabel("写真")
                }
                header
                    .padding(.horizontal, CoffeeSpacing.titleEdge)
                    .padding(.top, 24)

                let rows = RecordDetail.infoRows(for: record)
                if !rows.isEmpty {
                    SectionHeading("基本情報")
                    VStack(spacing: 1) {
                        ForEach(rows, id: \.label) { row in
                            InfoRow(label: row.label, value: row.value)
                        }
                    }
                    // 行の隙間から区切り線の色を見せるため、coffeeCard() ではなく切り抜きで角を丸める
                    .background(Color.coffeeSeparator)
                    .clipShape(.rect(cornerRadius: CoffeeSize.cardRadius))
                    .padding(.horizontal, CoffeeSpacing.edge)
                }

                if let taste = RecordDetail.taste(for: record) {
                    SectionHeading("味")
                    VStack(spacing: CoffeeSpacing.small) {
                        TasteChart(taste: taste)
                        Text(taste.summary)
                            .font(.footnote)
                            .foregroundStyle(Color.coffeeSecondaryText)
                            .padding(.horizontal, CoffeeSpacing.edge)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, CoffeeSpacing.medium)
                    .padding(.bottom, CoffeeSpacing.edge)
                    .coffeeCard()
                    .padding(.horizontal, CoffeeSpacing.edge)
                }

                if let tastingNotes = record.tastingNotes {
                    SectionHeading("テイスティングノート")
                    NoteCard(text: tastingNotes)
                }

                if let memo = record.memo {
                    SectionHeading("メモ")
                    NoteCard(text: memo)
                }

                Button(role: .destructive) {
                    confirmsDelete = true
                } label: {
                    // カード全体を押せるよう、大きさと背景は label の中で付ける
                    Text("この記録を削除")
                        // 画面全体の文字色に上書きされないよう、削除の赤を明示する
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, minHeight: CoffeeSize.rowMinHeight)
                        .coffeeCard()
                        .contentShape(.rect(cornerRadius: CoffeeSize.cardRadius))
                }
                    .padding(.horizontal, CoffeeSpacing.edge)
                    .padding(.top, 36)
                    .confirmationDialog("この記録を削除しますか？", isPresented: $confirmsDelete, titleVisibility: .visible) {
                        Button("削除", role: .destructive, action: delete)
                    } message: {
                        Text("削除すると元に戻せません。")
                    }
            }
            .padding(.bottom, 32)
        }
        .ignoresSafeArea(edges: photo == nil ? [] : .top)
        .background(Color.coffeeBackground)
        .foregroundStyle(Color.coffeeText)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("編集") { edits = true }
            }
        }
        .sheet(isPresented: $edits) {
            RecordEditorSheet(record: record)
        }
    }

    /// 日付・店、名称、総合評価
    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text([CoffeeDateFormat.long(record.date), record.shop].compactMap { $0 }.joined(separator: " · "))
                .coffeeCondensed(size: 15, weight: .medium, relativeTo: .subheadline)
                .tracking(1.8)
                .foregroundStyle(Color.coffeeSecondaryText)
            Text(record.name)
                .font(.coffeeName(size: 30))
                .lineSpacing(6)
                .accessibilityAddTraits(.isHeader)
            Text(String(repeating: "★", count: record.rating))
                .coffeeStars(size: 24, relativeTo: .title2)
                .tracking(3)
                .foregroundStyle(Color.coffeeAccent)
                .accessibilityLabel("総合評価 \(record.rating) / 5")
        }
    }

    private func delete() {
        modelContext.delete(record)
        dismiss()
    }
}

/// 基本情報の 1 行。特に大きい文字サイズでは横に並ばないので、項目名の下に値を置く
struct InfoRow: View {
    let label: String
    let value: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: CoffeeSpacing.tight) {
                    Text(label)
                        .font(.subheadline)
                        .foregroundStyle(Color.coffeeSecondaryText)
                    Text(value)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack {
                    Text(label)
                    Spacer()
                    Text(value)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(.horizontal, CoffeeSpacing.edge)
        // 1 行なら最小の高さに収まり、折り返したときだけ効く余白
        .padding(.vertical, 10)
        .frame(minHeight: CoffeeSize.rowMinHeight)
        .background(Color.coffeeCard)
        .accessibilityElement(children: .combine)
    }
}

private struct SectionHeading: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.custom("HiraMinProN-W6", size: 15, relativeTo: .subheadline))
            .tracking(0.6)
            .foregroundStyle(Color.coffeeSecondaryText)
            // カードの中の文字より少し内側から始める
            .padding(.horizontal, CoffeeSpacing.edge + CoffeeSpacing.titleEdge)
            .padding(.top, 28)
            .padding(.bottom, 6)
            .accessibilityAddTraits(.isHeader)
    }
}

/// テイスティングノートやメモなど、長めの文章を載せるカード
private struct NoteCard: View {
    let text: String

    var body: some View {
        Text(text)
            .lineSpacing(6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, CoffeeSpacing.edge)
            .padding(.vertical, 14)
            .coffeeCard()
            .padding(.horizontal, CoffeeSpacing.edge)
    }
}

/// 味 6 軸のレーダーチャート。未入力の軸は中心に置く
struct TasteChart: View {
    let taste: RecordDetail.Taste

    /// 軸の名前 1 行の高さの目安。標準の文字サイズで 20
    @ScaledMetric(relativeTo: .subheadline) private var labelHeight: CGFloat = 20

    var body: some View {
        // 文字が大きくなった分だけ、図の大きさは変えずに軸の名前を上下へ離し、全体を高くする
        let extra = max(0, labelHeight - 20)
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius: CGFloat = 96
            let count = taste.values.count

            func point(axis: Int, ratio: CGFloat) -> CGPoint {
                // 香りを真上に置き、時計回りに並べる
                let angle = -CGFloat.pi / 2 + CGFloat(axis) * 2 * .pi / CGFloat(count)
                return CGPoint(x: center.x + cos(angle) * radius * ratio,
                               y: center.y + sin(angle) * radius * ratio)
            }

            func polygon(_ ratios: [CGFloat]) -> Path {
                Path { path in
                    for (axis, ratio) in ratios.enumerated() {
                        let p = point(axis: axis, ratio: ratio)
                        axis == 0 ? path.move(to: p) : path.addLine(to: p)
                    }
                    path.closeSubpath()
                }
            }

            // 目盛り（1〜5）と軸
            for level in 1...5 {
                let ratio = CGFloat(level) / 5
                context.stroke(polygon(Array(repeating: ratio, count: count)), with: .color(.coffeeStarOff), lineWidth: 1)
            }
            for axis in 0..<count {
                var line = Path()
                line.move(to: center)
                line.addLine(to: point(axis: axis, ratio: 1))
                context.stroke(line, with: .color(.coffeeStarOff), lineWidth: 1)
            }

            // 値
            let values = polygon(taste.values.map { CGFloat($0.value ?? 0) / 5 })
            context.fill(values, with: .color(Color.coffeeAccent.opacity(0.22)))
            context.stroke(values, with: .color(.coffeeAccent), style: StrokeStyle(lineWidth: 2, lineJoin: .round))

            // 軸の名前
            for (axis, item) in taste.values.enumerated() {
                let label = Text(item.name).font(.subheadline).foregroundStyle(Color.coffeeText)
                var p = point(axis: axis, ratio: 1.22)
                p.y += p.y < center.y ? -extra / 2 : extra / 2
                context.draw(label, at: p)
            }
        }
        .frame(width: 320, height: 260 + extra * 2)
        .accessibilityElement()
        .accessibilityLabel("味のチャート：\(taste.summary)")
    }
}

#if DEBUG
#Preview("写真あり・長い名前", traits: .sampleRecords) {
    SampleRecordView(.full) { record in
        NavigationStack { RecordDetailScreen(record: record) }
    }
}

#Preview("写真なし", traits: .sampleRecords) {
    SampleRecordView(.partial) { record in
        NavigationStack { RecordDetailScreen(record: record) }
    }
}

#Preview("ダーク", traits: .sampleRecords) {
    SampleRecordView(.full) { record in
        NavigationStack { RecordDetailScreen(record: record) }
    }
    .preferredColorScheme(.dark)
}

#Preview("文字サイズ大", traits: .sampleRecords) {
    SampleRecordView(.full) { record in
        NavigationStack { RecordDetailScreen(record: record) }
    }
    .dynamicTypeSize(.accessibility3)
}
#endif
