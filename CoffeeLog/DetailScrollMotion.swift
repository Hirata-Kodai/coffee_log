import CoreGraphics

/// 詳細画面のスクロールに合わせた動きの計算。
/// minY は写真の上端の位置で、止まっているとき 0、上へスクロールすると負、下へ引くと正になる。
/// 描画側（MainActor の外）から呼ばれるので nonisolated にする
enum DetailScrollMotion {
    /// 上へスクロールしたとき、写真を本文の半分の速さで動かすためのずらし幅
    nonisolated static func photoOffset(minY: CGFloat, reducesMotion: Bool) -> CGFloat {
        guard !reducesMotion, minY < 0 else { return 0 }
        return -minY / 2
    }

    /// 下へ引いたとき、写真の下端を固定したまま上のすき間を埋める拡大率
    nonisolated static func photoScale(minY: CGFloat, height: CGFloat, reducesMotion: Bool) -> CGFloat {
        guard !reducesMotion, minY > 0, height > 0 else { return 1 }
        return (height + minY) / height
    }

    /// 豆の名前がナビゲーションバーの下に隠れたら、バーに名前を出す。barBottom が 0 のうちは位置が未確定
    nonisolated static func showsTitle(nameBottom: CGFloat, barBottom: CGFloat) -> Bool {
        barBottom > 0 && nameBottom <= barBottom
    }
}
