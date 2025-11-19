# Text_Compator 修复摘要

## 已修复的问题

### 1. 快捷键注册时序问题
**问题描述**：应用启动时快捷键无法注册，导致快捷键功能完全不起作用。

**原因分析**：
- 在 SwiftUI App 生命周期中，`ComparisonStore` 初始化时就尝试注册快捷键
- 此时 `NSApplication.shared.isRunning` 可能还是 false，导致注册被延迟
- 原有的延迟逻辑使用 `DispatchQueue.main.async` 可能在 Carbon 事件系统完全初始化前执行

**修复方案**：
- 在 `AppDelegate.applicationDidFinishLaunching` 中添加延迟通知机制
- 应用完全启动后（延迟 0.5 秒）发送 `AppDidFullyLaunch` 通知
- `ComparisonStore` 监听该通知并重新注册快捷键
- 移除 `TextCaptureManager` 中不可靠的 `isRunning` 检查和延迟逻辑

**修改文件**：
- `Sources/TextCompator/TextCompatorApp.swift`
- `Sources/TextCompator/ComparisonStore.swift`
- `Sources/TextCompator/TextCaptureManager.swift`

### 2. 并发安全警告
**问题描述**：构建时出现数据竞争警告。

**原因分析**：
- `ComparisonStore.performComparison` 中使用 `weak store = self` 在并发环境中不安全
- 在 `Task.detached` 和 `MainActor.run` 之间传递 self 引用导致潜在竞争

**修复方案**：
- 将 `[weak store = self]` 改为在主线程闭包中使用 `[weak self]`
- 确保所有对 self 的访问都在 MainActor 上下文中

**修改文件**：
- `Sources/TextCompator/ComparisonStore.swift`

### 3. Package.swift 缺少 products 声明
**问题描述**：使用命令行 `swift build` 时出现链接错误。

**原因分析**：
- Package.swift 缺少 `products` 字段
- Swift Package Manager 需要明确知道要构建什么产品

**修复方案**：
- 添加 `products: [.executable(name: "TextCompator", targets: ["TextCompator"])]`

**修改文件**：
- `Package.swift`

### 4. 辅助功能权限提示缺失
**问题描述**：应用需要辅助功能权限但没有明确的用户提示。

**修复方案**：
- 在 `Info.plist` 中添加 `NSAppleEventsUsageDescription`
- 在应用启动时检查辅助功能权限
- 如果未授权，显示友好的提示对话框并提供打开系统设置的快捷方式

**修改文件**：
- `Scripts/build_app.sh`
- `Sources/TextCompator/TextCompatorApp.swift`

## 构建和运行

### 构建应用
```bash
# 使用构建脚本（推荐）
bash Scripts/build_app.sh

# 或使用 Xcode Swift 工具链
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift build -c release
```

### 运行应用
```bash
open TextCompator.app
```

### 首次运行注意事项
1. 应用会提示授予辅助功能权限
2. 点击"打开系统设置"按钮，在系统设置中授予权限
3. 重启应用使快捷键生效

## 默认快捷键
- 第一次捕获：⌘⇧1
- 第二次捕获：⌘⇧2

## 自定义快捷键
1. 点击菜单栏图标
2. 选择"设置" → "自定义快捷键..."
3. 点击"录制"按钮
4. 按下您想要的快捷键组合
5. 点击"保存"

## 技术细节

### 快捷键注册流程
1. `TextCompatorApp` 初始化时创建 `ComparisonStore`
2. `ComparisonStore` 在 `init()` 中创建 `TextCaptureManager` 并调用 `registerHotKeys()`
3. `AppDelegate.applicationDidFinishLaunching` 在应用完全启动后发送通知
4. `ComparisonStore` 收到通知后重新注册快捷键，确保 Carbon 事件系统已就绪

### 文本捕获机制
1. 优先使用 Accessibility API 获取选中文本
2. 如果失败，使用模拟 Cmd+C 从剪贴板读取
3. 如果用户未开启"自动复制到剪贴板"，会恢复原剪贴板内容

## 已知限制
- 需要 macOS 14.0 或更高版本
- 需要授予辅助功能权限
- 构建时有一个来自系统 API 的并发安全警告（不影响功能）
