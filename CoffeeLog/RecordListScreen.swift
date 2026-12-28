import SwiftData
import SwiftUI

/// 一覧画面。並べ替えの選択は次回起動時も覚えておく
struct RecordListScreen: View {
    @AppStorage("recordSortOrder") private var sortOrder: RecordSortOrder = .rating
    @State private var searchText = ""
    @State private var addsRecord = false

    var body: some View {
        NavigationStack {
            RecordList(sortOrder: sortOrder, searchText: searchText)
                .searchable(text: $searchText, prompt: "豆の名前で検索")
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Picker("並べ替え", selection: $sortOrder) {
                                ForEach(RecordSortOrder.allCases) { order in
                                    Text(order.menuLabel).tag(order)
                                }
                            }
                        } label: {
                            Label("並べ替え", systemImage: "arrow.up.arrow.down")
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            addsRecord = true
                        } label: {
                            // ボタンの文字色指定は glassProminent では効かないので、記号に直接色を付ける
                            Image(systemName: "plus")
                                .foregroundStyle(Color.coffeeOnAccent)
                        }
                        .accessibilityLabel("記録を追加")
                        .buttonStyle(.glassProminent)
                        .tint(.coffeeAccent)
                    }
                }
                .sheet(isPresented: $addsRecord) {
                    RecordEditorSheet()
                }
                .navigationDestination(for: CoffeeRecord.self) { record in
                    RecordDetailScreen(record: record)
                }
        }
    }
}

/// 並び順と検索条件で取り出した記録の一覧。行を左にスワイプすると削除できる
struct RecordList: View {
    let sortOrder: RecordSortOrder
    let searchText: String
    @Query private var records: [CoffeeRecord]
    @Environment(\.modelContext) private var modelContext
    /// スワイプで削除を選び、確認待ちの記録
    @State private var pendingDelete: CoffeeRecord?

    init(sortOrder: RecordSortOrder, searchText: String) {
        self.sortOrder = sortOrder
        self.searchText = searchText
        _records = Query(filter: RecordSearch.predicate(matching: searchText), sort: sortOrder.sortDescriptors)
    }

    var body: some View {
        List {
            // タイトルは行ではなく見出しに置く（行に置くと List の切り抜きで文字の左端が欠ける）
            Section {
                if records.isEmpty {
                    emptyView
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            } header: {
                VStack(alignment: .leading, spacing: CoffeeSpacing.tight) {
                    Text("COFFEE LOG")
                        .coffeeCondensed(size: 44, weight: .bold, relativeTo: .largeTitle)
                        .foregroundStyle(Color.coffeeAccent)
                    Text("\(sortOrder.label) · \(records.count)杯")
                        .font(.subheadline)
                        .foregroundStyle(Color.coffeeSecondaryText)
                }
                .textCase(nil)
                .recordListHeader(bottom: 0)
            }

            switch sortOrder {
            case .rating:
                Section {
                    rows(records, showsDate: true)
                }
            case .newest:
                ForEach(DaySection.group(records, calendar: .current)) { section in
                    Section {
                        rows(section.records, showsDate: false)
                    } header: {
                        Text(CoffeeDateFormat.long(section.day))
                            .coffeeCondensed(size: 15, weight: .medium, relativeTo: .subheadline)
                            .tracking(1.8)
                            .foregroundStyle(Color.coffeeSecondaryText)
                            .recordListHeader(bottom: 6)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(18)
        .scrollContentBackground(.hidden)
        .background(Color.coffeeBackground)
        .foregroundStyle(Color.coffeeText)
        .confirmationDialog(
            "この記録を削除しますか？",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { record in
            Button("削除", role: .destructive) {
                modelContext.delete(record)
                pendingDelete = nil
            }
        } message: { record in
            Text("「\(record.name)」を削除すると元に戻せません。")
        }
    }

    private func rows(_ records: [CoffeeRecord], showsDate: Bool) -> some View {
        ForEach(records) { record in
            // NavigationLink をそのまま行にすると右に「>」が付くので、透明にして重ねる
            RecordRow(record: record, showsDate: showsDate)
                .background {
                    NavigationLink(value: record) { EmptyView() }.opacity(0)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.coffeeCard)
                .listRowSeparatorTint(Color.coffeeSeparator)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    // role: .destructive にすると確認前に行が消えるアニメーションになるので、色だけ赤にする
                    Button("削除", systemImage: "trash") { pendingDelete = record }
                        .tint(.red)
                }
        }
    }

    @ViewBuilder private var emptyView: some View {
        if let keyword = searchText.nilIfBlank {
            // 標準の ContentUnavailableView.search は、検索語が長いと見出しが途中で切れる
            ContentUnavailableView {
                Label {
                    Text("「\(keyword)」に一致する記録がありません")
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "magnifyingglass")
                }
            } description: {
                Text("豆の名前の一部で検索できます")
            }
        } else {
            ContentUnavailableView(
                "まだ記録がありません",
                systemImage: "cup.and.saucer",
                description: Text("右上の + から飲んだコーヒーを記録できます")
            )
        }
    }
}

private extension View {
    /// 一覧のタイトルと日付の見出しの左端を、画面の端から titleEdge にそろえる
    func recordListHeader(bottom: CGFloat) -> some View {
        // insetGrouped の見出しに List が付ける左の余白（16）を打ち消し、titleEdge だけにする
        padding(.leading, -16)
            .listRowInsets(EdgeInsets(top: 0, leading: CoffeeSpacing.titleEdge, bottom: bottom, trailing: CoffeeSpacing.titleEdge))
    }
}

/// 一覧の 1 行。特に大きい文字サイズでは横に並ばないので、★ と日付を名前と店の下に置く
struct RecordRow: View {
    let record: CoffeeRecord
    let showsDate: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: CoffeeSpacing.small) {
                    texts
                    HStack(spacing: CoffeeSpacing.medium) { ratingAndDate }
                }
            } else {
                HStack(spacing: CoffeeSpacing.medium) {
                    texts
                    VStack(alignment: .trailing, spacing: CoffeeSpacing.tight) { ratingAndDate }
                }
            }
        }
        .padding(.horizontal, CoffeeSpacing.edge)
        .padding(.vertical, 13)
        .background(Color.coffeeCard)
        .accessibilityElement(children: .combine)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(record.name)
                .font(.coffeeName(size: 18))
                // 明朝は行間が詰まって見えるので、2 行以上になったときに広げる
                .lineSpacing(6)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.coffeeSecondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var ratingAndDate: some View {
        RatingStars(rating: record.rating)
        if showsDate {
            Text(CoffeeDateFormat.short(record.date))
                .coffeeCondensed(size: 14, weight: .medium, relativeTo: .subheadline)
                .tracking(1.4)
                .foregroundStyle(Color.coffeeSecondaryText)
        }
    }

    /// 店と焙煎度のうち入力済みのものを「·」でつなぐ
    private var subtitle: String? {
        let parts = [record.shop, record.roast?.label].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

struct RatingStars: View {
    let rating: Int

    var body: some View {
        let on = Text(String(repeating: "★", count: rating)).foregroundStyle(Color.coffeeAccent)
        let off = Text(String(repeating: "★", count: max(0, 5 - rating))).foregroundStyle(Color.coffeeStarOff)
        Text("\(on)\(off)")
            .coffeeStars(size: 14, relativeTo: .subheadline)
            .tracking(1)
            .accessibilityLabel("評価 \(rating) / 5")
    }
}

#if DEBUG
#Preview("評価の高い順", traits: .sampleRecords) {
    RecordListScreen()
}

#Preview("新しい順", traits: .sampleRecords) {
    NavigationStack {
        RecordList(sortOrder: .newest, searchText: "")
    }
}

#Preview("ダーク", traits: .sampleRecords) {
    RecordListScreen()
        .preferredColorScheme(.dark)
}

#Preview("文字サイズ大", traits: .sampleRecords) {
    RecordListScreen()
        .dynamicTypeSize(.accessibility3)
}

#Preview("検索結果 0 件", traits: .sampleRecords) {
    NavigationStack {
        RecordList(sortOrder: .rating, searchText: "ブルーマウンテン")
    }
}

#Preview("0 件") {
    RecordListScreen()
        .modelContainer(try! .coffeeLog(inMemory: true))
}
#endif
