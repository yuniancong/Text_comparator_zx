import Carbon
import Foundation

// MARK: - Capture State

enum CaptureState: Equatable {
    case idle                           // Ready for first capture
    case firstCaptured(String)         // First text captured, waiting for second
    case comparing                      // Currently comparing
    case completed(ComparisonResult)   // Comparison complete

    var statusText: String {
        switch self {
        case .idle:
            return "准备捕获"
        case .firstCaptured:
            return "已捕获第一段文本 - 请按第二个快捷键"
        case .comparing:
            return "正在比较..."
        case .completed:
            return "比较完成"
        }
    }
}

// MARK: - Comparison Result

struct ComparisonResult: Identifiable, Codable, Equatable {
    let id: UUID
    let text1: String
    let text2: String
    let diff: DiffResult
    let timestamp: Date
    let mode: ComparisonMode

    init(text1: String, text2: String, diff: DiffResult, mode: ComparisonMode) {
        self.id = UUID()
        self.text1 = text1
        self.text2 = text2
        self.diff = diff
        self.timestamp = Date()
        self.mode = mode
    }
}

// MARK: - Comparison Mode

enum ComparisonMode: String, CaseIterable, Codable, Identifiable {
    case character = "字符"
    case word = "单词"
    case line = "行"

    var id: String { self.rawValue }

    var description: String {
        switch self {
        case .character: return "逐字符比较"
        case .word: return "逐单词比较"
        case .line: return "逐行比较"
        }
    }
}

// MARK: - Diff Result

struct DiffResult: Codable, Equatable {
    let changes: [Change]
    let similarityPercent: Double
    let addedCount: Int
    let removedCount: Int
    let unchangedCount: Int

    enum Change: Codable, Equatable {
        case insert(String, position: Int)
        case delete(String, position: Int)
        case equal(String, position: Int)

        var text: String {
            switch self {
            case .insert(let str, _), .delete(let str, _), .equal(let str, _):
                return str
            }
        }

        var position: Int {
            switch self {
            case .insert(_, let pos), .delete(_, let pos), .equal(_, let pos):
                return pos
            }
        }
    }
}

// MARK: - History Retention Policy

struct HistoryRetentionPolicy: Codable {
    var maxCount: Int = 50
    var maxAgeDays: Int = 7

    static let `default` = HistoryRetentionPolicy()

    var maxCountOptions: [Int] {
        [10, 25, 50, 100, 200]
    }

    var maxAgeDaysOptions: [Int] {
        [1, 7, 14, 30, 90, 365]
    }
}

// MARK: - Keyboard Shortcut Configuration

struct KeyboardShortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: ModifierKeys

    struct ModifierKeys: Codable, Equatable, OptionSet {
        let rawValue: UInt32

        static let command = ModifierKeys(rawValue: 1 << 0)
        static let shift = ModifierKeys(rawValue: 1 << 1)
        static let option = ModifierKeys(rawValue: 1 << 2)
        static let control = ModifierKeys(rawValue: 1 << 3)

        var carbonFlags: UInt32 {
            var flags: UInt32 = 0
            if self.contains(.command) { flags |= UInt32(cmdKey) }
            if self.contains(.shift) { flags |= UInt32(shiftKey) }
            if self.contains(.option) { flags |= UInt32(optionKey) }
            if self.contains(.control) { flags |= UInt32(controlKey) }
            return flags
        }

        var description: String {
            var parts: [String] = []
            if self.contains(.control) { parts.append("⌃") }
            if self.contains(.option) { parts.append("⌥") }
            if self.contains(.shift) { parts.append("⇧") }
            if self.contains(.command) { parts.append("⌘") }
            return parts.joined()
        }
    }

    // 默认快捷键
    static let defaultFirstCapture = KeyboardShortcut(
        keyCode: 18,  // 键 "1"
        modifiers: [.command, .shift]
    )

    static let defaultSecondCapture = KeyboardShortcut(
        keyCode: 19,  // 键 "2"
        modifiers: [.command, .shift]
    )

    var displayString: String {
        modifiers.description + keyCodeToString(keyCode)
    }

    private func keyCodeToString(_ code: UInt32) -> String {
        // 数字键 0-9
        switch code {
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 23: return "5"
        case 22: return "6"
        case 26: return "7"
        case 28: return "8"
        case 25: return "9"
        case 29: return "0"
        // 字母键 A-Z
        case 0: return "A"
        case 11: return "B"
        case 8: return "C"
        case 2: return "D"
        case 14: return "E"
        case 3: return "F"
        case 5: return "G"
        case 4: return "H"
        case 34: return "I"
        case 38: return "J"
        case 40: return "K"
        case 37: return "L"
        case 46: return "M"
        case 45: return "N"
        case 31: return "O"
        case 35: return "P"
        case 12: return "Q"
        case 15: return "R"
        case 1: return "S"
        case 17: return "T"
        case 32: return "U"
        case 9: return "V"
        case 13: return "W"
        case 7: return "X"
        case 16: return "Y"
        case 6: return "Z"
        default: return "[\(code)]"
        }
    }
}

struct ShortcutConfiguration: Codable {
    var firstCapture: KeyboardShortcut
    var secondCapture: KeyboardShortcut

    static let `default` = ShortcutConfiguration(
        firstCapture: .defaultFirstCapture,
        secondCapture: .defaultSecondCapture
    )
}
