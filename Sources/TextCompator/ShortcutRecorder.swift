import AppKit
import SwiftUI
import Carbon

extension Notification.Name {
    static let shortcutRecordingStarted = Notification.Name("ShortcutRecordingStarted")
    static let shortcutRecordingEnded = Notification.Name("ShortcutRecordingEnded")
}

/// A view that records keyboard shortcuts
struct ShortcutRecorderView: View {
    let title: String
    @Binding var shortcut: KeyboardShortcut
    @State private var isRecording = false
    @State private var recordedKeys: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            HStack {
                // Display area
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isRecording ? Color.blue : Color.gray, lineWidth: 2)
                        .frame(height: 44)

                    if isRecording {
                        HStack(spacing: 4) {
                            Image(systemName: "keyboard")
                                .foregroundStyle(.blue)
                            Text(recordedKeys.isEmpty ? "按下快捷键..." : recordedKeys)
                                .foregroundStyle(recordedKeys.isEmpty ? .secondary : .primary)
                        }
                    } else {
                        Text(shortcut.displayString)
                            .font(.system(.body, design: .monospaced))
                    }
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    if !isRecording {
                        startRecording()
                    }
                }

                // Record/Clear button
                Button(isRecording ? "取消" : "录制") {
                    if isRecording {
                        stopRecording(save: false)
                    } else {
                        startRecording()
                    }
                }
                .buttonStyle(.bordered)
            }

            if isRecording {
                Text("按下您想要的快捷键组合，按 ESC 取消")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(
            ShortcutRecorderHostingView(
                isRecording: $isRecording,
                recordedKeys: $recordedKeys,
                onShortcutRecorded: { recorded in
                    shortcut = recorded
                    stopRecording(save: true)
                }
            )
            .frame(width: 0, height: 0)
        )
    }

    private func startRecording() {
        isRecording = true
        recordedKeys = ""
        NotificationCenter.default.post(name: .shortcutRecordingStarted, object: nil)
    }

    private func stopRecording(save: Bool) {
        isRecording = false
        recordedKeys = ""
        NotificationCenter.default.post(name: .shortcutRecordingEnded, object: nil)
    }
}

/// NSView wrapper to capture keyboard events
struct ShortcutRecorderHostingView: NSViewRepresentable {
    @Binding var isRecording: Bool
    @Binding var recordedKeys: String
    var onShortcutRecorded: (KeyboardShortcut) -> Void

    func makeNSView(context: Context) -> ShortcutRecorderNSView {
        let view = ShortcutRecorderNSView()
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ nsView: ShortcutRecorderNSView, context: Context) {
        nsView.isEnabled = isRecording
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            isRecording: $isRecording,
            recordedKeys: $recordedKeys,
            onShortcutRecorded: onShortcutRecorded
        )
    }

    class Coordinator: NSObject, ShortcutRecorderDelegate {
        @Binding var isRecording: Bool
        @Binding var recordedKeys: String
        var onShortcutRecorded: (KeyboardShortcut) -> Void

        init(
            isRecording: Binding<Bool>,
            recordedKeys: Binding<String>,
            onShortcutRecorded: @escaping (KeyboardShortcut) -> Void
        ) {
            self._isRecording = isRecording
            self._recordedKeys = recordedKeys
            self.onShortcutRecorded = onShortcutRecorded
        }

        func shortcutRecorded(keyCode: UInt32, modifiers: KeyboardShortcut.ModifierKeys, displayString: String) {
            recordedKeys = displayString
            let shortcut = KeyboardShortcut(keyCode: keyCode, modifiers: modifiers)
            onShortcutRecorded(shortcut)
        }

        func shortcutRecordingCancelled() {
            isRecording = false
            recordedKeys = ""
        }
    }
}

protocol ShortcutRecorderDelegate: AnyObject {
    func shortcutRecorded(keyCode: UInt32, modifiers: KeyboardShortcut.ModifierKeys, displayString: String)
    func shortcutRecordingCancelled()
}

class ShortcutRecorderNSView: NSView {
    weak var delegate: ShortcutRecorderDelegate?
    var isEnabled = false {
        didSet {
            if isEnabled {
                window?.makeFirstResponder(self)
            }
        }
    }

    override var acceptsFirstResponder: Bool {
        return isEnabled
    }

    override func keyDown(with event: NSEvent) {
        guard isEnabled else {
            super.keyDown(with: event)
            return
        }

        // Cancel on ESC
        if event.keyCode == 53 {
            delegate?.shortcutRecordingCancelled()
            return
        }

        // Parse modifiers
        var modifiers: KeyboardShortcut.ModifierKeys = []
        if event.modifierFlags.contains(.command) {
            modifiers.insert(.command)
        }
        if event.modifierFlags.contains(.shift) {
            modifiers.insert(.shift)
        }
        if event.modifierFlags.contains(.option) {
            modifiers.insert(.option)
        }
        if event.modifierFlags.contains(.control) {
            modifiers.insert(.control)
        }

        // Require at least one modifier key
        guard !modifiers.isEmpty else {
            NSSound.beep()
            return
        }

        // Create display string
        var displayParts: [String] = []
        if modifiers.contains(.control) { displayParts.append("⌃") }
        if modifiers.contains(.option) { displayParts.append("⌥") }
        if modifiers.contains(.shift) { displayParts.append("⇧") }
        if modifiers.contains(.command) { displayParts.append("⌘") }

        let keyString = event.charactersIgnoringModifiers?.uppercased() ?? "?"
        displayParts.append(keyString)

        let displayString = displayParts.joined()

        delegate?.shortcutRecorded(
            keyCode: UInt32(event.keyCode),
            modifiers: modifiers,
            displayString: displayString
        )
    }
}
