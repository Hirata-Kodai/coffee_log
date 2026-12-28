import SwiftUI
import Testing
import UIKit
@testable import CoffeeLog

// TODO（文字サイズの設定への追従）
// [x] 日付・タイトルの文字は、文字サイズの設定に合わせて大きくなる
// [x] ★ は、文字サイズの設定に合わせて大きくなる
// [x] 標準の文字サイズでは、指定した大きさのまま（見た目を変えない）
// [x] 基本情報の行は、特に大きい文字サイズで項目名と値を縦に並べる
// [x] 基本情報の行は、文字が折り返しても上下に余白が残る
// [x] 基本情報の行は、標準の文字サイズでは高さ 46 のまま
// [x] 味のチャートは、最大の文字サイズで上下の軸の名前が収まる高さになる
// [x] 味のチャートは、標準の文字サイズでは高さ 260 のまま
// [x] 一覧の ★ は、文字サイズの設定に合わせて大きくなる
// [x] 一覧の行は、特に大きい文字サイズで ★ と日付を名前と店の下に置く
// [x] 一覧の行は、標準の文字サイズでは ★ と日付を右に置いたまま（高さが名前と店だけで決まる）

@MainActor
struct DynamicTypeTests {
    /// 幅 361（iPhone 17 のカードの幅）に置いたときの大きさ
    private func size(_ view: some View, at typeSize: DynamicTypeSize) -> CGSize {
        UIHostingController(rootView: view.dynamicTypeSize(typeSize))
            .sizeThatFits(in: CGSize(width: 361, height: CGFloat.greatestFiniteMagnitude))
    }

    @Test func 日付とタイトルの文字は文字サイズの設定に合わせて大きくなる() {
        let date = Text("2026.09.25").coffeeCondensed(size: 15, weight: .medium, relativeTo: .subheadline)
        #expect(size(date, at: .accessibility3).height > size(date, at: .large).height * 1.5)
    }

    @Test func 星は文字サイズの設定に合わせて大きくなる() {
        let stars = Text("★").coffeeStars(size: 24, relativeTo: .title2)
        #expect(size(stars, at: .accessibility3).height > size(stars, at: .large).height * 1.5)
    }

    @Test func 標準の文字サイズでは指定した大きさのまま() {
        let date = Text("2026.09.25").coffeeCondensed(size: 15, weight: .medium, relativeTo: .subheadline)
        let fixedDate = Text("2026.09.25").font(.system(size: 15, weight: .medium).width(.condensed))
        #expect(size(date, at: .large) == size(fixedDate, at: .large))

        let stars = Text("★").coffeeStars(size: 24, relativeTo: .title2)
        #expect(size(stars, at: .large) == size(Text("★").font(.system(size: 24)), at: .large))
    }

    @Test func 基本情報の行は特に大きい文字サイズで縦に並べる() {
        let row = InfoRow(label: "購入形態", value: "豆")
        let oneLine = size(Text("豆"), at: .accessibility1).height
        #expect(size(row, at: .accessibility1).height >= oneLine * 2)
    }

    @Test func 基本情報の行は文字が折り返しても上下に余白が残る() {
        // 縦に並べる手前の大きさで、値が 2 行以上になる長さ
        let value = "イルガチェフェ地区ゲデブ村ウォルカ・サカロ農協とその周辺の小規模農家"
        let row = InfoRow(label: "農園", value: value)
        let singleLine = size(Text("豆"), at: .xxxLarge).height
        let height = size(row, at: .xxxLarge).height
        // 文字だけの高さは 1 行の高さの整数倍なので、余りが上下の余白になる
        #expect(height > singleLine * 2)
        #expect(height.truncatingRemainder(dividingBy: singleLine) >= 16)
    }

    @Test func 基本情報の行は標準の文字サイズでは高さ46のまま() {
        #expect(size(InfoRow(label: "購入形態", value: "豆"), at: .large).height == 46)
    }

    @Test func 味のチャートは最大の文字サイズで上下の軸の名前が収まる() throws {
        let label = size(Text("香り").font(.subheadline), at: .accessibility5).height
        // 直径 192 の図の上下に、名前が 1 行ずつ入る
        #expect(size(try chart(), at: .accessibility5).height >= 192 + label * 2)
    }

    @Test func 味のチャートは標準の文字サイズでは高さ260のまま() throws {
        #expect(size(try chart(), at: .large) == CGSize(width: 320, height: 260))
    }

    @Test func 一覧の星は文字サイズの設定に合わせて大きくなる() {
        let stars = RatingStars(rating: 3)
        #expect(size(stars, at: .accessibility3).height > size(stars, at: .large).height * 1.5)
    }

    @Test func 一覧の行は特に大きい文字サイズで星と日付を下に置く() {
        let texts = size(Text("タンザニア").font(.coffeeName(size: 18)), at: .accessibility1).height
            + size(Text("駅前").font(.subheadline), at: .accessibility1).height
        let stars = size(Text("★").coffeeStars(size: 14, relativeTo: .subheadline), at: .accessibility1).height
        #expect(size(row(), at: .accessibility1).height >= texts + stars + 26)
    }

    @Test func 一覧の行は標準の文字サイズでは星と日付を右に置いたまま() {
        let texts = size(Text("タンザニア").font(.coffeeName(size: 18)), at: .large).height
            + size(Text("駅前").font(.subheadline), at: .large).height
        // 名前と店の間 3 と、上下の余白 13 ずつ
        #expect(abs(size(row(), at: .large).height - (texts + 3 + 26)) < 1)
    }

    private func row() -> RecordRow {
        let record = CoffeeRecord(name: "タンザニア", rating: 3, date: .now, createdAt: .now)
        record.shop = "駅前"
        return RecordRow(record: record, showsDate: true)
    }

    private func chart() throws -> TasteChart {
        let record = CoffeeRecord(name: "豆", rating: 3, date: .now, createdAt: .now)
        record.aroma = 5
        return TasteChart(taste: try #require(RecordDetail.taste(for: record)))
    }
}
