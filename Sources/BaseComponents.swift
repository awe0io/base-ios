// 共用底子的 iOS 组件。需要 iOS 17 或更高，用 Xcode 26 或更高编译，和 BaseTokens.swift 一起加入工程。

import SwiftUI
import UIKit

// MARK: - 列表

/// 一组一张卡片。行与行之间自动加分隔线。
struct BaseSection<Content: View>: View {
    var title: String?
    var note: String?
    private let content: Content

    init(_ title: String? = nil, note: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.note = note
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BaseSpace.s2) {
            if let title {
                Text(title)
                    .font(.baseFootnote)
                    .foregroundStyle(Color.baseMuted)
                    .padding(.horizontal, BaseSpace.s1)
                    .accessibilityAddTraits(.isHeader)
            }
            VStack(spacing: 0) { content }
                .background(Color.baseCard)
                .clipShape(RoundedRectangle(cornerRadius: BaseRadius.card, style: .continuous))
            if let note {
                Text(note)
                    .font(.baseFootnote)
                    .foregroundStyle(Color.baseMuted)
                    .padding(.horizontal, BaseSpace.s1)
            }
        }
    }
}

/// 行与行之间的分隔线，1 点，和系统 List 的一样粗。
struct BaseDivider: View {
    var body: some View {
        Color.baseLine
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}

/// 单色线条图标加名称。Toggle、NavigationLink 的标签也用它。
struct BaseIconLabel: View {
    let title: String
    var systemImage: String?
    @ScaledMetric(relativeTo: .body) private var icon: CGFloat = 19

    var body: some View {
        HStack(spacing: BaseSpace.s3) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: icon))
                    .frame(width: BaseSize.icon + 4)
                    .accessibilityHidden(true)
            }
            Text(title).font(.baseBody)
        }
        .foregroundStyle(Color.baseInk)
    }
}

/// 一行：左边名称，右边当前值。放进 Button 或 NavigationLink 就能点。
struct BaseRow: View {
    let title: String
    var systemImage: String?
    var value: String?
    var showsArrow = false

    var body: some View {
        HStack(spacing: BaseSpace.s3) {
            BaseIconLabel(title: title, systemImage: systemImage)
            Spacer(minLength: BaseSpace.s2)
            if let value {
                Text(value)
                    .font(.baseCallout)
                    .monospacedDigit()
                    .foregroundStyle(Color.baseMuted)
                    .multilineTextAlignment(.trailing)
            }
            if showsArrow {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.baseMuted)
                    .accessibilityHidden(true)
            }
        }
        .baseRowFrame()
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// 列表行的统一尺寸。自己写的行也用它，例如 Toggle(…).baseRowFrame()。
    func baseRowFrame() -> some View {
        padding(.horizontal, BaseSpace.s4)
            .padding(.vertical, BaseSpace.s2)
            .frame(maxWidth: .infinity, minHeight: BaseSize.row, alignment: .leading)
            .contentShape(Rectangle())
    }
}

/// 点行时变成浅灰底。
struct BaseRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color.baseFill : Color.clear)
    }
}

// MARK: - 页面底色

extension View {
    /// 页面底色。一直铺到键盘后面，键盘的圆角旁边才不会露出白边。
    func baseBackground() -> some View {
        background { Color.baseGround.ignoresSafeArea() }
    }
}

// MARK: - 单选

/// 点开系统菜单来单选，选完立即生效。
struct BaseMenuRow<Value: Hashable>: View {
    let title: String
    var systemImage: String?
    let options: [(value: Value, name: String)]
    @Binding var selection: Value

    private var current: String {
        options.first { $0.value == selection }?.name ?? ""
    }

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { option in
                    Text(option.name).tag(option.value)
                }
            }
        } label: {
            HStack(spacing: BaseSpace.s3) {
                BaseIconLabel(title: title, systemImage: systemImage)
                Spacer(minLength: BaseSpace.s2)
                HStack(spacing: BaseSpace.s1) {
                    Text(current).font(.baseCallout)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(Color.baseMuted)
            }
            .baseRowFrame()
        }
        .buttonStyle(BaseRowButtonStyle())
        .accessibilityLabel(title)
        .accessibilityValue(current)
    }
}

// MARK: - 底部小条

struct BaseToast: Identifiable {
    let id = UUID()
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
}

private struct BaseToastModifier: ViewModifier {
    @Binding var toast: BaseToast?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let toast {
                    bar(toast)
                        .id(toast.id)
                        .padding(.horizontal, BaseSpace.s4)
                        .padding(.bottom, BaseSpace.s3)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.baseMotion(reduceMotion: reduceMotion), value: toast?.id)
            .task(id: toast?.id) {
                guard let shown = toast else { return }
                AccessibilityNotification.Announcement(shown.message).post()
                try? await Task.sleep(for: .seconds(voiceOver ? 10 : 5))
                guard !Task.isCancelled, toast?.id == shown.id else { return }
                toast = nil
            }
    }

    private func bar(_ item: BaseToast) -> some View {
        HStack(spacing: BaseSpace.s3) {
            Text(item.message).lineLimit(2)
            if let title = item.actionTitle {
                Button {
                    toast = nil
                    item.action?()
                } label: {
                    Text(title)
                        .fontWeight(.semibold)
                        .underline()
                        .frame(minWidth: BaseSize.touch, minHeight: BaseSize.touch)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .font(.baseCallout)
        .foregroundStyle(Color.baseOnToast)
        .padding(.horizontal, BaseSpace.s5)
        .frame(minHeight: BaseSize.touch)
        .background(Color.baseToast, in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
        .gesture(
            DragGesture(minimumDistance: 12).onEnded { drag in
                if drag.translation.height > 12 { toast = nil }
            }
        )
    }
}

extension View {
    /// 底部小条：5 秒后自己消失，开着旁白时 10 秒。
    func baseToast(_ toast: Binding<BaseToast?>) -> some View {
        modifier(BaseToastModifier(toast: toast))
    }
}

// MARK: - 空白页

/// 线稿加一句话，放在页面上三分之一处，不放按钮。
struct BaseEmptyState<Art: View>: View {
    let title: String
    let message: String
    private let art: Art

    /// art 放自己画的线稿，大小按 BaseSize.art。
    init(title: String, message: String, @ViewBuilder art: () -> Art) {
        self.title = title
        self.message = message
        self.art = art()
    }

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: 0) {
                    art
                        .frame(height: BaseSize.art)
                        .foregroundStyle(Color.baseInk)
                        .accessibilityHidden(true)
                        .padding(.bottom, BaseSpace.s4)
                    Text(title)
                        .font(.baseHeading)
                        .foregroundStyle(Color.baseInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.baseCallout)
                        .foregroundStyle(Color.baseMuted)
                        .padding(.top, BaseSpace.s2)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
                .frame(maxWidth: .infinity)
                .padding(.top, space.size.height * 0.22)
                .padding(.horizontal, BaseSpace.s5)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

extension BaseEmptyState where Art == AnyView {
    /// 没有自己的线稿时，用细线的 SF Symbol。
    init(title: String, message: String, systemImage: String) {
        self.init(title: title, message: message) {
            AnyView(Image(systemName: systemImage).font(.system(size: 52, weight: .thin)))
        }
    }
}

// MARK: - 骨架

/// 等 0.3 秒还没好才显示，加载很快时不闪。
struct BaseSkeletonRows: View {
    var count = 4
    var showsIcon = true
    @State private var isVisible = false
    @State private var isDim = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let widths: [CGFloat] = [170, 120, 200, 150]

    var body: some View {
        BaseSection {
            ForEach(0..<count, id: \.self) { index in
                if index > 0 { BaseDivider() }
                HStack(spacing: BaseSpace.s3) {
                    if showsIcon {
                        RoundedRectangle(cornerRadius: BaseRadius.small, style: .continuous)
                            .frame(width: 28, height: 28)
                    }
                    Capsule().frame(width: widths[index % widths.count], height: 11)
                }
                .foregroundStyle(Color.baseFill)
                .opacity(isDim ? 0.45 : 1)
                .baseRowFrame()
            }
        }
        .opacity(isVisible ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("正在加载")
        .task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            isVisible = true
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { isDim = true }
        }
    }
}

// MARK: - 按钮

/// 纯色按钮。primary 用在弹窗里，small 跟着某一行，plain 只有文字。
struct BaseButtonStyle: ButtonStyle {
    enum Kind { case primary, plain, small }

    var kind: Kind = .primary
    @Environment(\.baseAccent) private var accent
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(kind == .small ? .baseCallout.weight(.semibold) : .baseLabel)
            .lineLimit(1)
            .foregroundStyle(kind == .primary ? accent.onFill : accent.text)
            .padding(.horizontal, kind == .small ? BaseSpace.s4 : 22)
            .frame(minHeight: kind == .small ? 34 : BaseSize.touch)
            .background(background, in: Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
            .frame(minHeight: BaseSize.touch)
            .contentShape(Rectangle())
    }

    private var background: Color {
        switch kind {
        case .primary: accent.fill
        case .plain: .clear
        case .small: accent.soft
        }
    }
}

// MARK: - 悬浮胶囊

struct BaseDockAction {
    let title: String
    var isEnabled = true
    let action: () -> Void
}

/// 一条悬浮的玻璃胶囊，最多两颗按钮，主要的在右边。每颗最多四个字。
private struct BaseDock: View {
    let primary: BaseDockAction
    let secondary: BaseDockAction?

    var body: some View {
        HStack(spacing: BaseSpace.s1) {
            if let secondary {
                Button(secondary.title, action: secondary.action)
                    .buttonStyle(BaseButtonStyle(kind: .plain))
                    .disabled(!secondary.isEnabled)
            }
            Button(primary.title, action: primary.action)
                .buttonStyle(BaseButtonStyle())
                .disabled(!primary.isEnabled)
        }
        .padding(6)
        .modifier(BaseGlassCapsule())
        // 字再大也留在一行里，不把胶囊撑出屏幕。
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// iOS 26 起是系统液态玻璃，更早的系统用磨砂。两者都会跟随“降低透明度”。
private struct BaseGlassCapsule: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.glassEffect(.regular, in: Capsule())
        } else {
            content
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.baseLine))
                .shadow(color: .black.opacity(0.16), radius: 14, y: 8)
        }
    }
}

extension View {
    /// 在页面底部放一条悬浮胶囊，内容从下面滑过，滚到底时会自动让出位置。
    /// 和 baseToast 一起用时，先写 baseToast，再写 baseDock，小条才会在胶囊上方。
    func baseDock(primary: BaseDockAction, secondary: BaseDockAction? = nil) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            BaseDock(primary: primary, secondary: secondary)
                .padding(.top, BaseSpace.s3)
                .padding(.bottom, BaseSpace.s2)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - 没完成的事

/// 只说没好的那一件：差什么、为什么，旁边就是能解决它的按钮。
struct BaseStatusCard: View {
    enum Trailing {
        case action(String, () -> Void)
        /// 正在做，0 到 1。
        case progress(Double)
        /// 人不用做什么，会自动继续。
        case none
    }

    let title: String
    let reason: String
    let systemImage: String
    var trailing: Trailing = .none
    @ScaledMetric(relativeTo: .body) private var icon: CGFloat = 19

    var body: some View {
        HStack(spacing: BaseSpace.s3) {
            HStack(spacing: BaseSpace.s3) {
                Image(systemName: systemImage)
                    .font(.system(size: icon))
                    .frame(width: BaseSize.icon + 4)
                    .foregroundStyle(Color.baseInk)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.baseLabel).foregroundStyle(Color.baseInk)
                    Text(reason).font(.baseCallout).foregroundStyle(Color.baseMuted)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: BaseSpace.s2)
            switch trailing {
            case let .action(name, run):
                Button(name, action: run)
                    .buttonStyle(BaseButtonStyle(kind: .small))
                    .fixedSize()
            case let .progress(value):
                Text(value, format: .percent.precision(.fractionLength(0)))
                    .font(.baseCallout)
                    .monospacedDigit()
                    .foregroundStyle(Color.baseMuted)
            case .none:
                EmptyView()
            }
        }
        .baseRowFrame()
        .background(Color.baseCard, in: RoundedRectangle(cornerRadius: BaseRadius.card, style: .continuous))
    }
}

/// 已经好了的，合成一行小字：“其他都备份好了，今天 09:12”。
struct BaseDoneNote: View {
    let text: String

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "checkmark").imageScale(.small)
        }
        .font(.baseCallout)
        .foregroundStyle(Color.baseMuted)
        .padding(.horizontal, BaseSpace.s1)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 顶部栏和底栏

/// 按内容自己的宽度排，最多 limit。工具栏给左上这一项的宽度偏窄，不这样写标题会被截断。
private struct BaseIdealWidth: Layout {
    let limit: CGFloat

    private func size(_ subviews: Subviews) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let ideal = content.sizeThatFits(.unspecified)
        guard ideal.width > limit else { return ideal }
        return content.sizeThatFits(ProposedViewSize(width: limit, height: nil))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        size(subviews)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(size(subviews)))
    }
}

/// 主页面的顶部栏。保留系统导航栏，只把标题换到左上角。
private struct BaseTopBar<Actions: View>: ViewModifier {
    let title: String
    let showsActions: Bool
    let actions: Actions

    func body(content: Content) -> some View {
        content
            // 系统标题还设着：旁白和返回菜单要用，只是不显示。
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .baseHidesSystemTitle()
            .toolbar {
                titleItem
                if showsActions {
                    ToolbarItemGroup(placement: .topBarTrailing) { actions }
                }
            }
    }

    @ToolbarContentBuilder
    private var titleItem: some ToolbarContent {
        if #available(iOS 26, *) {
            // 标题不放在玻璃上。
            ToolbarItem(placement: .topBarLeading) { label }
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarLeading) { label }
        }
    }

    private var label: some View {
        BaseIdealWidth(limit: 220) {
            Text(title)
                .baseTitle()
                .lineLimit(1)
                // 栏的高度固定，字太大会被切掉。
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
    }
}

/// 顶部栏里的图标按钮。相邻的几颗由系统合成一颗玻璃。
struct BaseBarButton: View {
    /// 不显示，给旁白用，一定要写。
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: systemImage, action: action)
            .labelStyle(.iconOnly)
            .tint(Color.baseInk)
    }
}

private extension View {
    /// 不显示系统标题，但旁白和返回菜单还能用。iOS 17 没有直接的写法，用一个空的占住位置。
    @ViewBuilder
    func baseHidesSystemTitle() -> some View {
        if #available(iOS 18, *) {
            toolbar(removing: .title)
        } else {
            toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
                }
            }
        }
    }
}

extension View {
    /// 主页面的顶部栏：左上标题，右上最多两颗按钮，“+”放最后。
    func baseTopBar<Actions: View>(_ title: String, @ViewBuilder actions: () -> Actions) -> some View {
        modifier(BaseTopBar(title: title, showsActions: true, actions: actions()))
    }

    /// 没有按钮的主页面。
    func baseTopBar(_ title: String) -> some View {
        modifier(BaseTopBar(title: title, showsActions: false, actions: EmptyView()))
    }

    /// 点进去的页面：只有系统返回按钮，收起底栏。标题自己用 baseTitle() 写在内容第一行。
    func baseSubpage(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .baseHidesSystemTitle()
            .toolbar(.hidden, for: .tabBar)
    }

    /// 加在 TabView 外面，滚动时底栏一直完整显示。
    @ViewBuilder
    func baseTabBar() -> some View {
        if #available(iOS 26, *) {
            tabBarMinimizeBehavior(.never)
        } else {
            self
        }
    }
}

// MARK: - 搜索

/// 从顶部栏的放大镜进来。键盘自动弹出，点“取消”回到原来的页面。
struct BaseSearchPage<Content: View>: View {
    let prompt: String
    @Binding var text: String
    private let content: Content
    @State private var isSearching = false
    @Environment(\.dismiss) private var dismiss

    init(prompt: String, text: Binding<String>, @ViewBuilder content: () -> Content) {
        self.prompt = prompt
        self._text = text
        self.content = content()
    }

    var body: some View {
        content
            .baseSubpage("搜索")
            .searchable(
                text: $text,
                isPresented: $isSearching,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text(prompt)
            )
            .onAppear { isSearching = true }
            .onChange(of: isSearching) { _, isActive in
                guard !isActive else { return }
                text = ""
                dismiss()
            }
    }
}

// MARK: - 能左滑的列表

struct BaseSwipeAction {
    let title: String
    let systemImage: String
    let action: () -> Void
}

extension View {
    /// 加在 List 上，看起来和 BaseSection 一样。
    func baseList() -> some View {
        listStyle(.insetGrouped)
            .listSectionSpacing(BaseSpace.s6)
            .environment(\.defaultMinListRowHeight, BaseSize.row)
            .contentMargins(.top, BaseSpace.s4, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .baseBackground()
    }

    /// 加在 List 的每一行上，行里照常用 BaseRow。
    func baseListRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.baseCard)
            .listRowSeparatorTint(Color.baseLine)
            .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
            .alignmentGuide(.listRowSeparatorTrailing) { $0.width }
    }

    /// 左滑：删除在最右边，最多再加一个动作。只在 List 里有效。
    /// 撤销不了的删除把 asksFirst 设为 true，再给这一行加 baseConfirm。
    func baseSwipe(
        asksFirst: Bool = false,
        delete: @escaping () -> Void,
        other: BaseSwipeAction? = nil
    ) -> some View {
        swipeActions(edge: .trailing, allowsFullSwipe: !asksFirst) {
            // destructive 会让这一行马上消失，要先问的就不能用。
            Button(role: asksFirst ? nil : .destructive, action: delete) {
                Label("删除", systemImage: "trash")
            }
            .tint(Color.baseSwipeDelete)
            if let other {
                Button(action: other.action) {
                    Label(other.title, systemImage: other.systemImage)
                }
                .tint(Color.baseSwipeOther)
            }
        }
    }
}

// MARK: - 确认

extension View {
    /// 做撤销不了的事之前问一次。挂在触发它的那一行上，不挂在整页上。
    func baseConfirm(
        _ question: String,
        isPresented: Binding<Bool>,
        message: String,
        confirmTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        confirmationDialog(question, isPresented: isPresented, titleVisibility: .visible) {
            Button(confirmTitle, role: .destructive, action: action)
        } message: {
            Text(message)
        }
        .sensoryFeedback(.warning, trigger: isPresented.wrappedValue) { _, isShown in isShown }
    }
}

/// 页面最后一行的红字删除，点了从这一行弹出确认。
struct BaseDeleteRow: View {
    let title: String
    let question: String
    let message: String
    /// 写动作和数量，例如“删除 12 件”。
    let confirmTitle: String
    let action: () -> Void
    @State private var isConfirming = false

    var body: some View {
        Button { isConfirming = true } label: {
            Text(title)
                .font(.baseBody)
                .foregroundStyle(Color.baseDanger)
                .baseRowFrame()
        }
        .buttonStyle(BaseRowButtonStyle())
        .baseConfirm(
            question,
            isPresented: $isConfirming,
            message: message,
            confirmTitle: confirmTitle,
            action: action
        )
    }
}

// MARK: - 加载失败

/// 整页没拿到内容，也没有旧内容时用。
struct BaseLoadFailed: View {
    var title = "没有加载出来"
    let reason: String
    var isRetrying: Bool
    let retry: () -> Void

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: 0) {
                    Image(systemName: "icloud.slash")
                        .font(.system(size: 52, weight: .thin))
                        .frame(height: BaseSize.art)
                        .foregroundStyle(Color.baseInk)
                        .accessibilityHidden(true)
                        .padding(.bottom, BaseSpace.s4)
                    Text(title)
                        .font(.baseHeading)
                        .foregroundStyle(Color.baseInk)
                        .accessibilityAddTraits(.isHeader)
                    Text(reason)
                        .font(.baseCallout)
                        .foregroundStyle(Color.baseMuted)
                        .padding(.vertical, BaseSpace.s2)
                    Button(isRetrying ? "正在重试" : "重试", action: retry)
                        .buttonStyle(BaseButtonStyle(kind: .small))
                        .disabled(isRetrying)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
                .frame(maxWidth: .infinity)
                .padding(.top, space.size.height * 0.22)
                .padding(.horizontal, BaseSpace.s5)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

// MARK: - 示例

/// 演示标题、没完成的事、列表、单选、小条和悬浮胶囊怎么搭配。内容是虚构的。
struct BaseExampleScreen: View {
    private enum Interval: Hashable { case daily, weekly, off }

    @State private var interval = Interval.weekly
    @State private var includesPhotos = true
    @State private var progress: Double?
    @State private var toast: BaseToast?
    @Environment(\.baseAccent) private var accent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: BaseSpace.s6) {
                Text("备份").baseTitle().padding(.horizontal, BaseSpace.s1)
                VStack(alignment: .leading, spacing: BaseSpace.s3) {
                    if let progress {
                        BaseStatusCard(title: "照片还差 12 张", reason: "正在备份", systemImage: "camera", trailing: .progress(progress))
                    } else {
                        BaseStatusCard(
                            title: "照片还差 38 张",
                            reason: "网络断开了",
                            systemImage: "camera",
                            trailing: .action("继续") { progress = 0.84 }
                        )
                    }
                    BaseDoneNote(text: "其他都备份好了，今天 09:12")
                }
                BaseSection("设置") {
                    Toggle(isOn: $includesPhotos) {
                        BaseIconLabel(title: "包括照片", systemImage: "camera")
                    }
                    .tint(accent.fill)
                    .baseRowFrame()
                    BaseDivider()
                    BaseMenuRow(
                        title: "自动备份",
                        systemImage: "clock",
                        options: [(Interval.daily, "每天"), (Interval.weekly, "每周"), (Interval.off, "关闭")],
                        selection: $interval
                    )
                    BaseDivider()
                    BaseRow(title: "存储空间", systemImage: "internaldrive", value: "2.4 GB")
                }
            }
            .padding(BaseSpace.s4)
            .frame(maxWidth: BaseSize.page)
            .frame(maxWidth: .infinity)
        }
        .baseBackground()
        .baseToast($toast)
        .baseDock(
            primary: BaseDockAction(title: "立即备份") {
                toast = BaseToast(message: "没有备份，网络断开了", actionTitle: "重试")
            },
            secondary: BaseDockAction(title: "整理") {}
        )
        .baseSubpage("备份")
    }
}

/// 演示底栏、顶部栏、左滑、撤销、确认和搜索怎么搭配。内容是虚构的。
struct BaseExampleTabs: View {
    private struct Item: Identifiable {
        let id = UUID()
        let title: String
        let time: String
    }

    private enum Page: Hashable { case search, backup }

    @State private var items = [
        Item(title: "交房租", time: "上午"),
        Item(title: "给妈妈打电话", time: "18:30"),
        Item(title: "取快递", time: "今天")
    ]
    @State private var path: [Page] = []
    @State private var query = ""
    @State private var toast: BaseToast?

    var body: some View {
        TabView {
            NavigationStack(path: $path) {
                today
                    .navigationDestination(for: Page.self) { page in
                        switch page {
                        case .search: search
                        case .backup: BaseExampleScreen()
                        }
                    }
            }
            .tabItem { Label("今天", systemImage: "list.bullet") }

            NavigationStack {
                BaseLoadFailed(reason: "网络断开了，连上后再试。", isRetrying: false) {}
                    .baseBackground()
                    .baseTopBar("日历")
            }
            .tabItem { Label("日历", systemImage: "calendar") }
        }
        .baseTabBar()
    }

    private var today: some View {
        List {
            Section {
                ForEach(items) { item in
                    BaseRow(title: item.title, value: item.time)
                        .baseListRow()
                        .baseSwipe(delete: { remove(item) })
                }
            }
            Section {
                Button { path.append(.backup) } label: {
                    BaseRow(title: "备份", showsArrow: true)
                }
                .buttonStyle(BaseRowButtonStyle())
                .baseListRow()
            }
            if !items.isEmpty {
                Section {
                    BaseDeleteRow(
                        title: "全部删除",
                        question: "删除今天的全部事情？",
                        message: "删除后不能恢复。",
                        confirmTitle: "删除 \(items.count) 件"
                    ) { items.removeAll() }
                    .baseListRow()
                }
            }
        }
        .baseList()
        .baseToast($toast)
        .baseTopBar("今天") {
            BaseBarButton(title: "搜索", systemImage: "magnifyingglass") { path.append(.search) }
            BaseBarButton(title: "添加", systemImage: "plus") {
                items.append(Item(title: "买牛奶", time: "今天"))
            }
        }
    }

    private var search: some View {
        BaseSearchPage(prompt: "搜索", text: $query) {
            List(items.filter { query.isEmpty || $0.title.localizedStandardContains(query) }) { item in
                BaseRow(title: item.title, value: item.time).baseListRow()
            }
            .baseList()
        }
    }

    private func remove(_ item: Item) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items.remove(at: index)
        toast = BaseToast(message: "已删除“\(item.title)”", actionTitle: "撤销") {
            withAnimation { items.insert(item, at: min(index, items.count)) }
        }
    }
}

#Preview("主页面") {
    BaseExampleTabs().baseAccent(.standard)
}

#Preview("默认的蓝") {
    NavigationStack { BaseExampleScreen() }.baseAccent(.standard)
}

#Preview("换成绿色") {
    BaseExampleTabs().baseAccent(BaseAccent(
        fill: Color(light: 0x187E37, dark: 0x187E37),
        onFill: .white,
        text: Color(light: 0x187E37, dark: 0x3DD467),
        soft: Color(light: 0xE3F0E7, dark: 0x15291C)
    ))
}
