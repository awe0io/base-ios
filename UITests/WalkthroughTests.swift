import XCTest

/// 像人一样把示例点一遍，每一步检查结果并截图。图片写到环境变量 SHOTS_DIR 指的文件夹。
@MainActor
final class WalkthroughTests: XCTestCase {
    private let app = XCUIApplication()
    /// 深浅由外面切换模拟器，这里只用来给图片起名。
    private let theme = ProcessInfo.processInfo.environment["THEME"] ?? "light"

    func testWalkthrough() {
        continueAfterFailure = true

        launch()
        let call = app.staticTexts["给妈妈打电话"].firstMatch
        expect(call, "首页的列表")
        expect(app.tabBars.firstMatch, "底栏")
        shot("01-today")

        row("给妈妈打电话").swipeLeft(velocity: .slow)
        shot("02-swipe")
        tap(app.buttons["删除"].firstMatch, "左滑的删除")
        expect(app.buttons["撤销"].firstMatch, "撤销")
        shot("03-undo")
        launch()

        // 小条只停 5 秒，截图太慢，所以重新来一遍再点撤销。
        row("给妈妈打电话").swipeLeft(velocity: .slow)
        tap(app.buttons["删除"].firstMatch, "左滑的删除")
        tap(app.buttons["撤销"].firstMatch, "撤销")
        expect(call, "撤销后回来的那一行")

        tap(app.buttons["全部删除"].firstMatch, "全部删除")
        expect(app.buttons["删除 3 件"].firstMatch, "确认按钮")
        shot("04-confirm")
        launch()

        tap(app.buttons["搜索"].firstMatch, "放大镜")
        let field = app.searchFields.firstMatch
        expect(field, "搜索框")
        expect(app.keyboards.keys.firstMatch, "键盘自动弹出")
        if field.exists {
            let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
            XCTAssertEqual(XCTWaiter.wait(for: [focused], timeout: 20), .completed, "搜索框应该自动获得焦点")
            shot("05-search")
            field.typeText("房")
            expect(app.staticTexts["交房租"].firstMatch, "搜索结果")
            XCTAssertFalse(app.staticTexts["取快递"].firstMatch.isHittable, "不相关的结果应该被筛掉")
            shot("06-search-results")
        }
        launch()

        tap(row("备份"), "备份")
        expect(app.buttons["立即备份"].firstMatch, "悬浮胶囊")
        XCTAssertFalse(app.tabBars.firstMatch.isHittable, "点进去以后底栏应该收起")
        shot("07-subpage")
        tap(app.buttons["立即备份"].firstMatch, "立即备份")
        expect(app.buttons["重试"].firstMatch, "小条")
        shot("08-toast")
        launch()

        tap(app.tabBars.buttons["日历"].firstMatch, "日历")
        expect(app.buttons["重试"].firstMatch, "加载失败的重试")
        shot("09-load-failed")

        launch("-page", "empty")
        expect(app.staticTexts["还没有清单"].firstMatch, "空白页")
        shot("10-empty")
        launch("-page", "loading")
        shot("11-loading")
        launch("-accent", "green")
        tap(row("备份"), "备份")
        expect(app.buttons["立即备份"].firstMatch, "悬浮胶囊")
        shot("12-green")
    }

    private func launch(_ extra: String...) {
        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"] + extra
        app.launch()
    }

    private func row(_ title: String) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
    }

    private func expect(_ element: XCUIElement, _ what: String, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 8), "没找到：\(what)", line: line)
    }

    private func tap(_ element: XCUIElement, _ what: String, line: UInt = #line) {
        guard element.waitForExistence(timeout: 8) else {
            XCTFail("点不到：\(what)", line: line)
            return
        }
        element.tap()
    }

    private func shot(_ name: String) {
        // 等动画停下来。
        Thread.sleep(forTimeInterval: 1)
        let image = XCUIScreen.main.screenshot()
        guard let folder = ProcessInfo.processInfo.environment["SHOTS_DIR"] else { return }
        let url = URL(fileURLWithPath: folder).appendingPathComponent("\(name)-\(theme).png")
        do {
            try image.pngRepresentation.write(to: url)
        } catch {
            XCTFail("截图没有写进去：\(error)")
        }
    }
}
