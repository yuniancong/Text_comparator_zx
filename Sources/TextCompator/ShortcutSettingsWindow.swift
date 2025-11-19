import AppKit
import SwiftUI

/// Window for configuring keyboard shortcuts
@MainActor
final class ShortcutSettingsWindow: NSObject {

    private static var currentWindow: NSWindow?

    /// Show shortcut settings window
    @MainActor
    static func show(settings: SettingsStore) {
        // Close existing window if any
        currentWindow?.close()

        // Create content view
        let contentView = ShortcutSettingsView(settings: settings)

        // Create window
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )

        window.title = "快捷键设置"
        window.contentView = NSHostingView(rootView: contentView)
        window.center()
        window.setFrameAutosaveName("TextComparatorShortcutSettingsWindow")
        window.makeKeyAndOrderFront(nil)
        window.isReleasedWhenClosed = false

        currentWindow = window
    }

    /// Close settings window
    @MainActor
    static func close() {
        currentWindow?.close()
        currentWindow = nil
    }
}

// MARK: - Shortcut Settings View

struct ShortcutSettingsView: View {
    @ObservedObject var settings: SettingsStore
    @State private var firstCapture: KeyboardShortcut
    @State private var secondCapture: KeyboardShortcut

    init(settings: SettingsStore) {
        self.settings = settings
        _firstCapture = State(initialValue: settings.shortcutConfiguration.firstCapture)
        _secondCapture = State(initialValue: settings.shortcutConfiguration.secondCapture)
    }

    var body: some View {
        VStack(spacing: 20) {
            // Header
            VStack(spacing: 8) {
                Image(systemName: "keyboard")
                    .font(.system(size: 48))
                    .foregroundStyle(.blue)

                Text("快捷键设置")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("点击录制按钮，然后按下您想要的快捷键组合")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top)

            Divider()

            // Shortcuts with recorders
            VStack(spacing: 16) {
                ShortcutRecorderView(
                    title: "第一次捕获",
                    shortcut: $firstCapture
                )

                ShortcutRecorderView(
                    title: "第二次捕获",
                    shortcut: $secondCapture
                )
            }

            Spacer()

            // Footer
            HStack(spacing: 12) {
                Button("恢复默认") {
                    firstCapture = .defaultFirstCapture
                    secondCapture = .defaultSecondCapture
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("取消") {
                    ShortcutSettingsWindow.close()
                }
                .buttonStyle(.bordered)
                .keyboardShortcut(.cancelAction)

                Button("保存") {
                    var config = settings.shortcutConfiguration
                    config.firstCapture = firstCapture
                    config.secondCapture = secondCapture
                    settings.shortcutConfiguration = config
                    ShortcutSettingsWindow.close()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .frame(width: 600, height: 500)
    }

}
