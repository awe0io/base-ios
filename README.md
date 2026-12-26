# 共用底子（iOS）

几个 iOS 项目共用的颜色、字号、间距和组件。需要 iOS 17 或更高，用 Xcode 26 或更高编译。

- `Sources/`：加进自己工程的两个文件。
- `Example/`：示例 App，内容是虚构的。
- `UITests/`：把示例点一遍，检查结果并截图。

每次推送到 `main`，GitHub 会编译示例并截图，结果在 [`previews`](../../tree/previews) 分支。

在自己的 Mac 上打开：

```bash
brew install xcodegen && xcodegen generate && open Base.xcodeproj
```
