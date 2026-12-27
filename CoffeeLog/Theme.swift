import SwiftUI
import UIKit

/// デザイン決定（グレージュ × プラム）の色。ダークモードは「エスプレッソ」案（茶色がかった黒 × 明るいプラム）
extension Color {
    static let coffeeBackground = Color(light: 0xE9E5DF, dark: 0x1C1816)
    static let coffeeCard = Color(light: 0xF3F0EB, dark: 0x2A2421)
    static let coffeeSeparator = Color(light: 0xD6CFC7, dark: 0x3A322E)
    /// プラム。暗い背景では沈むので、ダークでは明るくする
    static let coffeeAccent = Color(light: 0x5B1F3B, dark: 0xD08AA8)
    /// アクセント色で塗った上に載せる文字・記号
    static let coffeeOnAccent = Color(light: 0xF3F0EB, dark: 0x1C1816)
    static let coffeeText = Color(light: 0x221A1E, dark: 0xEDE6E0)
    static let coffeeSecondaryText = Color(light: 0x5E555A, dark: 0xA99F99)
    static let coffeeStarOff = Color(light: 0xC9C0B8, dark: 0x4A413C)
    /// 焙煎度などの選択中の項目の背景
    static let coffeeSelectedFill = Color(light: 0xFFFFFF, dark: 0x4A413C)
    /// 選択部品のうち、選ばれていない側の背景（coffeeCard に coffeeSeparator を 60% 重ねた色）
    static let coffeeUnselectedFill = Color(light: 0xE2DCD5, dark: 0x342C29)

    /// ライトとダークで切り替わる色。値は 0xRRGGBB
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Font {
    /// 豆の名前: ヒラギノ明朝 W6。Dynamic Type に追従する
    static func coffeeName(size: CGFloat) -> Font {
        .custom("HiraMinProN-W6", size: size, relativeTo: .body)
    }
}

// Liquid Glass との分担: 操作部品（ナビゲーションバー、ツールバー、検索欄、メニュー、確認ダイアログ、+ と ✓）は
// システムの Glass に任せ、背景色を付けない。記録の中身（画面の背景、行、カード、バッジ）は不透明な自前の色で塗る。

/// 余白のトークン。複数の場所で同じ意味で使う値だけを置き、1 か所だけの微調整はその場に数値で書く
enum CoffeeSpacing {
    /// ひとまとまりに見せる要素の間（金額と単位、星と日付など）
    static let tight: CGFloat = 4
    /// 見出しとその下の部品の間
    static let small: CGFloat = 8
    /// 横に並ぶ要素の間
    static let medium: CGFloat = 12
    /// 画面の端からカードまでと、カード・行の端から中身まで
    static let edge: CGFloat = 16
    /// 画面の端からタイトルまで（カードの外に置く大きな文字）
    static let titleEdge: CGFloat = 20
}

/// 大きさのトークン
enum CoffeeSize {
    static let cardRadius: CGFloat = 12
    /// カード内の 1 行・1 ボタンの最小の高さ
    static let rowMinHeight: CGFloat = 46
    /// 押せる範囲の最小の高さ（HIG の 44pt）
    static let tapTarget: CGFloat = 44
}

extension View {
    /// タイトル・日付: Oswald の代わりに SF の condensed で寄せる。
    /// size は標準の文字サイズでの大きさで、設定に合わせて style と同じ比率で拡大する
    func coffeeCondensed(size: CGFloat, weight: Font.Weight, relativeTo style: Font.TextStyle) -> some View {
        modifier(ScaledSystemFontModifier(size: size, weight: weight, width: .condensed, relativeTo: style))
    }

    /// ★ を並べる文字。大きさの扱いは coffeeCondensed と同じ
    func coffeeStars(size: CGFloat, relativeTo style: Font.TextStyle) -> some View {
        modifier(ScaledSystemFontModifier(size: size, weight: .regular, width: .standard, relativeTo: style))
    }

    /// 記録の中身を載せるカード。背景との色の差で区切り、影は付けない
    func coffeeCard() -> some View {
        modifier(CoffeeCardModifier())
    }

    /// 選択肢 1 つ分の見た目。選択中は太字にして明るく塗り、読み上げにも選択中と伝える。
    /// 塗った範囲全体を押せるよう、Button の外側ではなく label の中に付ける
    func coffeeBadge(isSelected: Bool, font: Font, unselectedFill: Color, in shape: some Shape) -> some View {
        modifier(CoffeeBadgeModifier(isSelected: isSelected, font: font, unselectedFill: unselectedFill, shape: shape))
    }
}

/// 大きさを指定したシステムフォントは Dynamic Type に追従しないので、大きさのほうを拡大する
private struct ScaledSystemFontModifier: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let weight: Font.Weight
    private let width: Font.Width

    init(size: CGFloat, weight: Font.Weight, width: Font.Width, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
        self.weight = weight
        self.width = width
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight).width(width))
    }
}

private struct CoffeeCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.background(Color.coffeeCard, in: .rect(cornerRadius: CoffeeSize.cardRadius))
    }
}

private struct CoffeeBadgeModifier<S: Shape>: ViewModifier {
    let isSelected: Bool
    let font: Font
    let unselectedFill: Color
    let shape: S

    func body(content: Content) -> some View {
        content
            .font(font.weight(isSelected ? .bold : .regular))
            .background(isSelected ? Color.coffeeSelectedFill : unselectedFill, in: shape)
            .contentShape(shape)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
