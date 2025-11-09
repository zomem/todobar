# Repository Guidelines

## 项目结构与模块组织
- 源码：`ToDoBar/`（入口 `AppDelegate.swift`，模型 `ToDo.swift`，通用扩展 `Extensions.swift`）
- 视图：`ToDoBar/view/`（如 `ContentView.swift`、`TodoList.swift`、`AboutView.swift`）
- 资源：`ToDoBar/Assets.xcassets/`
- 界面文件：`ToDoBar/Base.lproj/Main.storyboard`
- 工程：`ToDoBar.xcodeproj`
- 权限：`ToDoBar/ToDoBar.entitlements`

## 构建、测试与本地开发
- 打开工程（GUI 开发）：`open ToDoBar.xcodeproj`
- 命令行构建（Debug）：
  `xcodebuild -project ToDoBar.xcodeproj -scheme ToDoBar -configuration Debug build`
- 归档（Release）：
  `xcodebuild -project ToDoBar.xcodeproj -scheme ToDoBar -configuration Release archive`
- 说明：依赖通过 Xcode 的 Swift Package Manager 解析，首次构建会自动拉取。

## 代码风格与命名约定
- 语言：Swift 5+；缩进 2 空格；建议行宽 ≤ 120。
- 命名：类型/枚举/结构体用 PascalCase；函数/变量用 camelCase。
- 组织：文件名与主类型同名；视图放在 `view/`，不要与模型/业务混放。
- 格式化/静态检查：可本地使用 SwiftFormat/SwiftLint（仓库未强制）。

## 测试指南
- 当前无测试目标；建议新增 `ToDoBarTests`（XCTest）。
- 测试文件命名：`*Tests.swift`；按模块/视图分组。
- 运行（添加测试后）：
  `xcodebuild -project ToDoBar.xcodeproj -scheme ToDoBar test`

## 提交与 Pull Request
- 提交信息：推荐 Conventional Commits（例如：`feat: add reorder button`、`fix: crash on empty todo`）。
- PR 要求：变更说明、动机/影响、关联 issue、UI 变更截图；确保 Debug 可构建并自测通过。
- 文档/资源变更请同步更新 `README.md` 与相关截图/图标。

## 安全与配置提示
- 代码签名：在 Xcode 选择团队并设置唯一 Bundle Identifier。
- 切勿提交证书/密钥等敏感信息；仅提交必要配置与资源文件。

## Agent 专属说明（可选）
- 在本仓库内，智能体统一使用「简体中文」沟通与注释。
- 避免破坏性改动；需先沟通并获得确认后再执行。

