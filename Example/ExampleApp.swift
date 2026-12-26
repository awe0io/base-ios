import SwiftUI

/// 示例 App。启动参数：-page empty|loading 直接打开单个画面，-accent green 换强调色。
@main
struct ExampleApp: App {
    private let page = UserDefaults.standard.string(forKey: "page")
    private let accent = UserDefaults.standard.string(forKey: "accent")

    var body: some Scene {
        WindowGroup {
            content.baseAccent(accent == "green" ? .exampleGreen : .standard)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case "empty":
            NavigationStack {
                BaseEmptyState(title: "还没有清单", message: "点右上角的“+”新建一个。", systemImage: "list.bullet.rectangle")
                    .background(Color.baseGround)
                    .baseTopBar("清单") {
                        BaseBarButton(title: "添加", systemImage: "plus") {}
                    }
            }
        case "loading":
            NavigationStack {
                ScrollView { BaseSkeletonRows().padding(BaseSpace.s4) }
                    .background(Color.baseGround)
                    .baseTopBar("清单")
            }
        default:
            BaseExampleTabs()
        }
    }
}

extension BaseAccent {
    static let exampleGreen = BaseAccent(
        fill: Color(light: 0x187E37, dark: 0x187E37),
        onFill: .white,
        text: Color(light: 0x187E37, dark: 0x3DD467),
        soft: Color(light: 0xE3F0E7, dark: 0x15291C)
    )
}
