// 共用底子的取值，与 tokens.json 一致。改值时两边一起改。
// 需要 iOS 17 或更高，用 Xcode 26 或更高编译。

import SwiftUI
import UIKit

// MARK: - 颜色

extension Color {
    /// 浅色和深色各一个值。HC 是系统开启“增强对比度”时用的值，不写就沿用普通值。
    init(light: UInt32, dark: UInt32, lightHC: UInt32? = nil, darkHC: UInt32? = nil) {
        self.init(uiColor: UIColor { traits in
            let high = traits.accessibilityContrast == .high
            let hex: UInt32
            if traits.userInterfaceStyle == .dark {
                hex = high ? (darkHC ?? dark) : dark
            } else {
                hex = high ? (lightHC ?? light) : light
            }
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }

    /// 页面底色。上面放 ink、muted、accent-text、danger、success。
    static let baseGround = Color(light: 0xF6F6F7, dark: 0x000000)
    /// 卡片和列表分组，直接放在 ground 上，不描边、不加阴影。
    static let baseCard = Color(light: 0xFFFFFF, dark: 0x1C1C1E)
    /// 浮在内容上面的东西：菜单、弹窗、提示。只有它可以带阴影。
    static let baseRaised = Color(light: 0xFFFFFF, dark: 0x2C2C2E)
    /// 骨架、进度条轨道、输入框底色。放在 ground 或 card 上，不放在 raised 上。
    static let baseFill = Color(light: 0xE6E6E8, dark: 0x2C2C2E)
    /// 列表里的分隔线，1px。只做装饰，不单独承担含义。
    static let baseLine = Color(light: 0xE8E8EA, dark: 0x2E2E31)
    /// 没选中的单选、复选和开关的边框，在 ground 和 card 上不低于 3:1。
    static let baseControl = Color(light: 0x85858B, dark: 0x7C7C82)
    /// 标题、正文和图标。
    static let baseInk = Color(light: 0x0B0B0C, dark: 0xECECEE)
    /// 说明、时间、行尾的当前值。可用于 ground、card、raised。
    static let baseMuted = Color(light: 0x626267, dark: 0x9A9AA1, lightHC: 0x48484A, darkHC: 0xC7C7CC)
    /// 删除，以及填错时的提示。只作文字和图形，不铺成整块底色。可用于 ground、card、raised。
    static let baseDanger = Color(light: 0xC92A22, dark: 0xFF6961, lightHC: 0xA51D16, darkHC: 0xFF8A84)
    /// 完成的文字和图形。可用于 ground、card、raised。
    static let baseSuccess = Color(light: 0x187E37, dark: 0x3DD467, lightHC: 0x0F5F28, darkHC: 0x5BE07F)
    /// 左滑露出的删除按钮。只有这里可以把红色铺成底，上面放 on-swipe。
    static let baseSwipeDelete = Color(light: 0xC92A22, dark: 0xD0352C)
    /// 左滑露出的另一颗按钮，例如改时间。上面放 on-swipe。
    static let baseSwipeOther = Color(light: 0x6C6C72, dark: 0x5C5C62)
    /// 底部小条的底色，和页面明暗相反。
    static let baseToast = Color(light: 0x1C1C1E, dark: 0xF1F1F3)
    /// toast 上的文字和按钮。
    static let baseOnToast = Color(light: 0xFFFFFF, dark: 0x111113)
}

// MARK: - 强调色（每个项目换这里）

/// 一个项目的强调色。四个值要一起给。
struct BaseAccent {
    /// 主要按钮和开关的填充。
    var fill: Color
    /// 填充上的文字和图标，对比度不低于 4.5:1。
    var onFill: Color
    /// 可以点的字、选中的勾。
    var text: Color
    /// 行内小按钮的浅底，上面放 text。
    var soft: Color

    /// 默认的蓝。
    static let standard = BaseAccent(
        fill: Color(light: 0x0956ED, dark: 0x0956ED),
        onFill: Color(light: 0xFFFFFF, dark: 0xFFFFFF),
        text: Color(light: 0x0956ED, dark: 0x6293F3),
        soft: Color(light: 0xE1EBFD, dark: 0x11244A)
    )
}

private struct BaseAccentKey: EnvironmentKey {
    static let defaultValue = BaseAccent.standard
}

extension EnvironmentValues {
    var baseAccent: BaseAccent {
        get { self[BaseAccentKey.self] }
        set { self[BaseAccentKey.self] = newValue }
    }
}

extension View {
    /// 在最外层设一次，里面的组件和系统控件都会换色。
    func baseAccent(_ accent: BaseAccent) -> some View {
        environment(\.baseAccent, accent).tint(accent.text)
    }
}

// MARK: - 间距、圆角、尺寸

enum BaseSpace {
    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
    static let s7: CGFloat = 32
}

enum BaseRadius {
    static let card: CGFloat = 26
    static let float: CGFloat = 20
    static let field: CGFloat = 16
    static let small: CGFloat = 10
}

enum BaseSize {
    static let row: CGFloat = 53
    static let touch: CGFloat = 44
    static let dock: CGFloat = 56
    static let icon: CGFloat = 22
    static let art: CGFloat = 64
    static let page: CGFloat = 640
}

// MARK: - 字体（都跟随系统文字大小）

private struct BaseTitleModifier: ViewModifier {
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 26

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(Color.baseInk)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// 页面标题，默认 26 加粗，跟随系统文字大小。
    func baseTitle() -> some View {
        modifier(BaseTitleModifier())
    }
}

extension Font {
    /// 弹窗标题、空白页标题，默认 20。
    static let baseHeading = Font.title3.weight(.semibold)
    /// 列表行和正文，默认 17。
    static let baseBody = Font.body
    /// 按钮文字、需要强调的行标题，默认 17。
    static let baseLabel = Font.headline
    /// 行尾的当前值、说明，默认 15。
    static let baseCallout = Font.subheadline
    /// 分组标题和注脚，默认 13。
    static let baseFootnote = Font.footnote
}

// MARK: - 动效

extension Animation {
    /// 0.42 秒，平稳到位，不回弹。
    static let base = Animation.smooth(duration: 0.42)

    /// 系统开启“减弱动态效果”时换成 0.2 秒缓动。
    static func baseMotion(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .base
    }
}
