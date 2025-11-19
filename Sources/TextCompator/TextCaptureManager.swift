import AppKit
import Carbon
import Foundation

/// Manages text capture via keyboard shortcuts
@MainActor
final class TextCaptureManager: ObservableObject {

    // MARK: - Published Properties

    @Published var lastCapturedText: String?
    @Published var lastError: String?

    // MARK: - Configuration

    var autoCopyToClipboard: Bool = false
    var useAccessibilityAPI: Bool = false  // Future enhancement

    // MARK: - Keyboard Shortcut Registration

    nonisolated(unsafe) private var firstCaptureHotKey: EventHotKeyRef?
    nonisolated(unsafe) private var secondCaptureHotKey: EventHotKeyRef?
    nonisolated(unsafe) private var eventHandler: EventHandlerRef?

    // Shortcut configuration
    private var shortcutConfig: ShortcutConfiguration = .default

    // Callbacks
    var onFirstCapture: ((String) -> Void)?
    var onSecondCapture: ((String) -> Void)?

    // MARK: - Initialization

    init() {
        // Shortcuts will be registered when needed
    }

    deinit {
        unregisterHotKeys()
    }

    // MARK: - Public Methods

    /// Register global keyboard shortcuts
    func registerHotKeys(with config: ShortcutConfiguration? = nil) {
        // Update configuration if provided
        if let config = config {
            self.shortcutConfig = config
        }

        // Unregister existing shortcuts first
        unregisterHotKeys()

        // Install event handler first (before registering hotkeys)
        installEventHandler()

        // Register first capture shortcut
        let firstHotKeyID = EventHotKeyID(signature: OSType("TC01".fourCharCode), id: 1)
        var firstHotKey: EventHotKeyRef?

        let firstStatus = RegisterEventHotKey(
            shortcutConfig.firstCapture.keyCode,
            shortcutConfig.firstCapture.modifiers.carbonFlags,
            firstHotKeyID,
            GetApplicationEventTarget(),
            0,
            &firstHotKey
        )

        // Register second capture shortcut
        let secondHotKeyID = EventHotKeyID(signature: OSType("TC02".fourCharCode), id: 2)
        var secondHotKey: EventHotKeyRef?

        let secondStatus = RegisterEventHotKey(
            shortcutConfig.secondCapture.keyCode,
            shortcutConfig.secondCapture.modifiers.carbonFlags,
            secondHotKeyID,
            GetApplicationEventTarget(),
            0,
            &secondHotKey
        )

        // Surface failures with OSStatus codes so the UI can present actionable feedback.
        if firstStatus == noErr {
            self.firstCaptureHotKey = firstHotKey
            print("✅ 已注册第一次捕获快捷键: \(shortcutConfig.firstCapture.displayString)")
        } else {
            print("❌ 注册第一次捕获快捷键失败，状态码: \(firstStatus)")
        }

        if secondStatus == noErr {
            self.secondCaptureHotKey = secondHotKey
            print("✅ 已注册第二次捕获快捷键: \(shortcutConfig.secondCapture.displayString)")
        } else {
            print("❌ 注册第二次捕获快捷键失败，状态码: \(secondStatus)")
        }

        if firstStatus != noErr || secondStatus != noErr {
            let errors: [String] = [
                firstStatus != noErr ? "无法注册第一次捕获快捷键 (状态码: \(firstStatus))" : nil,
                secondStatus != noErr ? "无法注册第二次捕获快捷键 (状态码: \(secondStatus))" : nil
            ].compactMap { $0 }
            self.lastError = errors.joined(separator: "\n")
        } else {
            self.lastError = nil
        }
    }

    /// Unregister keyboard shortcuts
    nonisolated func unregisterHotKeys() {
        if let hotKey = firstCaptureHotKey {
            UnregisterEventHotKey(hotKey)
            firstCaptureHotKey = nil
        }

        if let hotKey = secondCaptureHotKey {
            UnregisterEventHotKey(hotKey)
            secondCaptureHotKey = nil
        }

        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }

    /// Capture text using Accessibility API (supports all apps)
    func captureSelectedTextViaAccessibility() -> String? {
        let systemWideElement = AXUIElementCreateSystemWide()

        var focusedElement: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(systemWideElement, kAXFocusedUIElementAttribute as CFString, &focusedElement)

        guard result == .success, let elementRef = focusedElement else {
            return nil
        }

        let element = elementRef as! AXUIElement

        // Strategy 1: Selected text attribute
        var selectedText: CFTypeRef?
        let selectedResult = AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &selectedText)

        if selectedResult == .success, let text = selectedText as? String, !text.isEmpty {
            return text
        }

        // Strategy 2: Selected range -> substring / attributed string
        if let rangeSelection = selectedTextFromRange(element: element) {
            return rangeSelection
        }

        // Strategy 3: Entire value attribute (fallback for controls without selection info)
        if let valueText = valueText(for: element) {
            return valueText
        }

        return nil
    }

    /// Capture text using multiple methods for maximum compatibility
    func captureText() -> String? {
        print("🔍 开始捕获文本...")

        // Method 1: Try Accessibility API first (works for most apps)
        print("  尝试方法1: Accessibility API")
        if let text = captureSelectedTextViaAccessibility() {
            print("  ✅ Accessibility API 成功，文本长度: \(text.count)")
            return text
        }
        print("  ⚠️ Accessibility API 失败，尝试备用方法")

        // Method 2: Simulate Cmd+C and read from clipboard (restoring previous content if needed)
        print("  尝试方法2: 剪贴板备用方法")
        if let text = captureUsingClipboardFallback() {
            print("  ✅ 剪贴板方法成功，文本长度: \(text.count)")
            return text
        }

        print("  ❌ 所有方法都失败了")
        return nil
    }

    /// Handle first capture trigger (can be called manually or by hotkey)
    func handleFirstCapture() {
        performFirstCapture()
    }

    /// Handle second capture trigger
    func handleSecondCapture() {
        performSecondCapture()
    }

    // MARK: - Private Methods

    private func performFirstCapture() {
        print("🎯 开始执行第一次捕获")
        guard let text = captureText(), !text.isEmpty else {
            let error = "无法获取文本。请选中文本后重试，或确保已授予辅助功能权限。"
            print("❌ 第一次捕获失败: \(error)")
            self.lastError = error
            return
        }

        print("✅ 第一次捕获成功，文本长度: \(text.count)")
        self.lastCapturedText = text
        self.lastError = nil
        self.onFirstCapture?(text)
    }

    private func performSecondCapture() {
        print("🎯 开始执行第二次捕获")
        guard let text = captureText(), !text.isEmpty else {
            let error = "无法获取文本。请选中文本后重试，或确保已授予辅助功能权限。"
            print("❌ 第二次捕获失败: \(error)")
            self.lastError = error
            return
        }

        print("✅ 第二次捕获成功，文本长度: \(text.count)")
        self.lastCapturedText = text
        self.lastError = nil
        self.onSecondCapture?(text)
    }

    /// Simulate Cmd+C keystroke to copy selected text
    private func simulateCopyCommand() {
        let source = CGEventSource(stateID: .hidSystemState)

        let keyDownEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: true)
        keyDownEvent?.flags = .maskCommand
        keyDownEvent?.post(tap: .cghidEventTap)

        let keyUpEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x08, keyDown: false)
        keyUpEvent?.flags = .maskCommand
        keyUpEvent?.post(tap: .cghidEventTap)
    }

    private func selectedTextFromRange(element: AXUIElement) -> String? {
        guard var range = selectedRange(for: element) else {
            return nil
        }

        if let fullText = valueText(for: element) {
            return substring(fullText, in: range)
        }

        if let attributed = attributedText(for: element, range: &range) {
            return attributed
        }

        return nil
    }

    private func selectedRange(for element: AXUIElement) -> CFRange? {
        var rangeValue: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeValue)
        guard status == .success,
              let rawValue = rangeValue,
              CFGetTypeID(rawValue) == AXValueGetTypeID() else {
            return nil
        }

        let axValue = unsafeBitCast(rawValue, to: AXValue.self)
        var cfRange = CFRange()
        guard AXValueGetValue(axValue, AXValueType.cfRange, &cfRange) else {
            return nil
        }

        return cfRange
    }

    private func attributedText(for element: AXUIElement, range: inout CFRange) -> String? {
        guard let rangeValue = AXValueCreate(.cfRange, &range) else {
            return nil
        }

        var attributedText: CFTypeRef?
        let status = AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXAttributedStringForRangeParameterizedAttribute as CFString,
            rangeValue,
            &attributedText
        )

        if status == .success, let attributed = attributedText as? NSAttributedString {
            return attributed.string
        }

        return nil
    }

    private func valueText(for element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &value)
        if status == .success, let text = value as? String, !text.isEmpty {
            return text
        }
        return nil
    }

    private func substring(_ text: String, in range: CFRange) -> String? {
        guard !text.isEmpty else { return nil }
        let nsText = text as NSString
        let start = max(0, min(nsText.length, range.location))
        let length = min(max(0, range.length), nsText.length - start)
        guard length > 0 else { return nil }
        return nsText.substring(with: NSRange(location: start, length: length))
    }

    private func captureUsingClipboardFallback() -> String? {
        let pasteboard = NSPasteboard.general
        let originalItems: [NSPasteboardItem]? = autoCopyToClipboard ? nil : pasteboard.snapshotItems()
        let previousChangeCount = pasteboard.changeCount

        simulateCopyCommand()

        guard waitForClipboardChange(since: previousChangeCount) else {
            restoreClipboardItems(originalItems)
            return nil
        }

        guard let text = pasteboard.string(forType: .string), !text.isEmpty else {
            restoreClipboardItems(originalItems)
            return nil
        }

        if !autoCopyToClipboard {
            restoreClipboardItems(originalItems)
        }

        return text
    }

    private func waitForClipboardChange(since changeCount: Int, timeout: TimeInterval = 0.6) -> Bool {
        let pasteboard = NSPasteboard.general
        let deadline = Date().addingTimeInterval(timeout)

        while Date() < deadline {
            if pasteboard.changeCount != changeCount {
                return true
            }
            RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.01))
        }

        return pasteboard.changeCount != changeCount
    }

    private func restoreClipboardItems(_ items: [NSPasteboardItem]?) {
        guard let items, !items.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects(items)
    }

    private func installEventHandler() {
        // Skip if already installed
        if eventHandler != nil {
            print("⚠️ 事件处理器已经安装，跳过")
            return
        }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))

        let callback: EventHandlerUPP = { (nextHandler, theEvent, userData) -> OSStatus in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                theEvent,
                UInt32(kEventParamDirectObject),
                UInt32(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            guard status == noErr else {
                print("❌ 获取快捷键ID失败，状态码: \(status)")
                return status
            }

            print("🔥 快捷键被触发，ID: \(hotKeyID.id)")

            // Get the manager instance from user data
            guard let userData = userData else {
                print("❌ userData 为 nil")
                return noErr
            }
            let manager = Unmanaged<TextCaptureManager>.fromOpaque(userData).takeUnretainedValue()

            Task { @MainActor in
                if hotKeyID.id == 1 {
                    print("📝 执行第一次捕获")
                    manager.handleFirstCapture()
                } else if hotKeyID.id == 2 {
                    print("📝 执行第二次捕获")
                    manager.handleSecondCapture()
                }
            }

            return noErr
        }

        let selfPointer = Unmanaged.passUnretained(self).toOpaque()

        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventType,
            selfPointer,
            &eventHandler
        )

        if installStatus == noErr {
            print("✅ 事件处理器安装成功")
        } else {
            print("❌ 事件处理器安装失败，状态码: \(installStatus)")
        }
    }
}

// MARK: - String Extension for FourCharCode

private extension String {
    var fourCharCode: FourCharCode {
        var result: FourCharCode = 0
        for char in utf8.prefix(4) {
            result = result << 8 + FourCharCode(char)
        }
        return result
    }
}

private extension NSPasteboard {
    func snapshotItems() -> [NSPasteboardItem] {
        pasteboardItems?.compactMap { item in
            let copy = NSPasteboardItem()
            item.types.forEach { type in
                if let data = item.data(forType: type) {
                    copy.setData(data, forType: type)
                }
            }
            return copy
        } ?? []
    }
}
