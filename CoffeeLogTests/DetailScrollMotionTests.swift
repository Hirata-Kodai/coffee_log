import CoreGraphics
import Testing
@testable import CoffeeLog

// TODO（詳細画面のスクロール連動）
// [x] 上へスクロールすると、写真は本文の半分の速さで動く
// [x] 止まっているときと下へ引いたときは、写真をずらさない
// [x] 下へ引くと、すき間が出ない大きさまで写真を拡大する
// [x] 止まっているときと上へスクロールしたときは、写真を拡大しない
// [x] 「視差効果を減らす」がオンなら、写真をずらさず拡大もしない
// [x] 豆の名前がバーの下に隠れたら、バーに名前を出す
// [x] バーの位置がまだ分からないうちは、バーに名前を出さない

struct DetailScrollMotionTests {
    @Test func 上へスクロールすると写真は本文の半分の速さで動く() {
        // 本文は 100 上がる。写真を 50 下げると、差し引き 50 だけ上がって見える
        #expect(DetailScrollMotion.photoOffset(minY: -100, reducesMotion: false) == 50)
    }

    @Test(arguments: [0, 80] as [CGFloat])
    func 止まっているときと下へ引いたときは写真をずらさない(minY: CGFloat) {
        #expect(DetailScrollMotion.photoOffset(minY: minY, reducesMotion: false) == 0)
    }

    @Test func 下へ引くとすき間が出ない大きさまで写真を拡大する() {
        // 下端を固定して 360 → 450 に伸ばすと、引いた 90 のすき間がちょうど埋まる
        #expect(DetailScrollMotion.photoScale(minY: 90, height: 360, reducesMotion: false) == 1.25)
    }

    @Test(arguments: [0, -100] as [CGFloat])
    func 止まっているときと上へスクロールしたときは写真を拡大しない(minY: CGFloat) {
        #expect(DetailScrollMotion.photoScale(minY: minY, height: 360, reducesMotion: false) == 1)
    }

    @Test(arguments: [-100, 90] as [CGFloat])
    func 視差効果を減らす設定では写真をずらさず拡大もしない(minY: CGFloat) {
        #expect(DetailScrollMotion.photoOffset(minY: minY, reducesMotion: true) == 0)
        #expect(DetailScrollMotion.photoScale(minY: minY, height: 360, reducesMotion: true) == 1)
    }

    @Test func 豆の名前がバーの下に隠れたらバーに名前を出す() {
        #expect(!DetailScrollMotion.showsTitle(nameBottom: 117, barBottom: 116))
        #expect(DetailScrollMotion.showsTitle(nameBottom: 116, barBottom: 116))
        #expect(DetailScrollMotion.showsTitle(nameBottom: -300, barBottom: 116))
    }

    @Test func バーの位置が分からないうちはバーに名前を出さない() {
        #expect(!DetailScrollMotion.showsTitle(nameBottom: -10, barBottom: 0))
    }
}
