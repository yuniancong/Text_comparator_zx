import AppKit
import Combine
import SwiftUI

/// Window for displaying text comparison results
@MainActor
final class ComparisonWindow: NSObject {

    private static var currentWindow: NSWindow?

    /// Show comparison window with result
    @MainActor
    static func show(result: ComparisonResult, store: ComparisonStore) {
        // Close existing window if any
        currentWindow?.close()

        // Create content view
        let contentView = ComparisonView(result: result, store: store)

        // Create window
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 700),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )

        window.title = "文本比较"
        window.contentView = NSHostingView(rootView: contentView)
        window.center()
        window.setFrameAutosaveName("TextComparatorComparisonWindow")
        window.isReleasedWhenClosed = false

        // 自动前置显示窗口（但不默认置顶，避免显示问题）
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        // 延迟设置置顶，确保窗口先正常显示
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            window.level = .floating
        }

        currentWindow = window
    }

    /// Toggle window always on top
    @MainActor
    static func toggleAlwaysOnTop() {
        guard let window = currentWindow else { return }
        if window.level == .floating {
            window.level = .normal
        } else {
            window.level = .floating
        }
    }

    /// Check if window is always on top
    @MainActor
    static var isAlwaysOnTop: Bool {
        currentWindow?.level == .floating
    }

    /// Close comparison window
    static func close() {
        currentWindow?.close()
        currentWindow = nil
    }
}

// MARK: - Comparison View

struct ComparisonView: View {
    @ObservedObject var store: ComparisonStore

    @State private var selectedMode: ComparisonMode
    @State private var isAlwaysOnTop: Bool = true  // 默认置顶
    private let matchColorPalette: [Color] = [
        Color(red: 0.99, green: 0.94, blue: 0.84),
        Color(red: 0.90, green: 0.97, blue: 0.91),
        Color(red: 0.88, green: 0.94, blue: 0.99),
        Color(red: 0.96, green: 0.90, blue: 0.97),
        Color(red: 0.95, green: 0.97, blue: 0.89),
        Color(red: 0.91, green: 0.88, blue: 0.99)
    ]

    init(result: ComparisonResult, store: ComparisonStore) {
        self.store = store
        _selectedMode = State(initialValue: result.mode)
    }

    // 使用store中的currentResult，确保总是显示最新的结果
    private var result: ComparisonResult {
        store.currentResult ?? ComparisonResult(
            text1: "",
            text2: "",
            diff: DiffResult(changes: [], similarityPercent: 0, addedCount: 0, removedCount: 0, unchangedCount: 0),
            mode: .line
        )
    }

    var body: some View {
        let movementInfo = buildMovementInfo()
        return VStack(spacing: 0) {
            // Header
            headerView

            Divider()

            // Main content - side by side comparison
            HSplitView {
                // Left side - Text 1
                textPanel(
                    title: "文本 1",
                    text: result.text1,
                    side: .left,
                    movementInfo: movementInfo
                )

                // Right side - Text 2
                textPanel(
                    title: "文本 2",
                    text: result.text2,
                    side: .right,
                    movementInfo: movementInfo
                )
            }
            .frame(minHeight: 400)

            Divider()

            // Footer with stats and controls
            footerView
        }
        .frame(minWidth: 700, minHeight: 500)
        .onReceive(store.$comparisonMode.removeDuplicates()) { newMode in
            if selectedMode != newMode {
                selectedMode = newMode
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                Text("文本比较")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                // 置顶按钮
                Button(action: {
                    ComparisonWindow.toggleAlwaysOnTop()
                    isAlwaysOnTop.toggle()
                }) {
                    Image(systemName: isAlwaysOnTop ? "pin.fill" : "pin.slash")
                        .font(.title3)
                        .foregroundStyle(isAlwaysOnTop ? .blue : .secondary)
                }
                .buttonStyle(.plain)
                .help(isAlwaysOnTop ? "取消置顶" : "保持置顶")

                Button(action: { ComparisonWindow.close() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("关闭窗口")
            }

            HStack {
                Text("相似度: \(String(format: "%.1f%%", result.diff.similarityPercent))")
                    .font(.headline)
                    .foregroundColor(similarityColor)

                Spacer()

                // Mode selector
                Picker("模式:", selection: $selectedMode) {
                    ForEach(ComparisonMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 250)
                .onChange(of: selectedMode) { _, newMode in
                    store.changeComparisonMode(newMode)
                }
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Text Panel

    enum Side {
        case left, right
    }

    private struct MovementInfo {
        let deleteToInsert: [Int: Int]
        let insertToDelete: [Int: Int]

        static let empty = MovementInfo(deleteToInsert: [:], insertToDelete: [:])
    }

    private struct LineChunk {
        let index: Int
        let change: DiffResult.Change
        let lines: [String]
        let startLineLeft: Int?
        let startLineRight: Int?
    }

    private struct LineBlock: Identifiable {
        enum Style {
            case equal(Color)
            case delete
            case insert
            case movedOut
            case movedIn
        }

        let id = UUID()
        let lineNumber: Int
        let text: String
        let style: Style
        let annotation: String?
    }

    private func buildMovementInfo() -> MovementInfo {
        guard result.mode == .line else {
            return .empty
        }

        var deleteMap: [String: [Int]] = [:]
        var insertMap: [String: [Int]] = [:]

        for (index, change) in result.diff.changes.enumerated() {
            switch change {
            case .delete(let text, _):
                let key = normalizeLineKey(text)
                deleteMap[key, default: []].append(index)
            case .insert(let text, _):
                let key = normalizeLineKey(text)
                insertMap[key, default: []].append(index)
            case .equal:
                continue
            }
        }

        var deleteToInsert: [Int: Int] = [:]
        var insertToDelete: [Int: Int] = [:]

        for (key, deleteIndices) in deleteMap {
            guard let insertIndices = insertMap[key], !insertIndices.isEmpty else { continue }
            let pairCount = min(deleteIndices.count, insertIndices.count)

            for pairIndex in 0..<pairCount {
                let deleteIndex = deleteIndices[pairIndex]
                let insertIndex = insertIndices[pairIndex]
                deleteToInsert[deleteIndex] = insertIndex
                insertToDelete[insertIndex] = deleteIndex
            }

            insertMap[key] = Array(insertIndices.dropFirst(pairCount))
        }

        return MovementInfo(deleteToInsert: deleteToInsert, insertToDelete: insertToDelete)
    }

    private func normalizeLineKey(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    private func textPanel(title: String, text: String, side: Side, movementInfo: MovementInfo) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.headline)

                Spacer()

                Button(action: {
                    copyToClipboard(text)
                }) {
                    Label("复制", systemImage: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            ScrollView {
                // 使用高亮显示的文本 - Kaleidoscope风格
                kaleidoscopeStyleView(side: side, movementInfo: movementInfo)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .background(Color(NSColor.textBackgroundColor))
            .cornerRadius(6)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Kaleidoscope Style View

    @ViewBuilder
    private func kaleidoscopeStyleView(side: Side, movementInfo: MovementInfo) -> some View {
        switch result.mode {
        case .line:
            lineDiffView(side: side, movementInfo: movementInfo)
        case .character, .word:
            lineComparisonView(side: side)
        }
    }

    private func splitLines(_ text: String) -> [String] {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        if normalized.isEmpty {
            return []
        }
        return normalized.components(separatedBy: "\n")
    }

    private func lineComparisonView(side: Side) -> some View {
        let leftLines = splitLines(result.text1)
        let rightLines = splitLines(result.text2)
        let maxCount = max(leftLines.count, rightLines.count)

        return VStack(alignment: .leading, spacing: 4) {
            if maxCount == 0 {
                Text("暂无内容")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(0..<maxCount, id: \.self) { index in
                    let line = side == .left
                        ? (index < leftLines.count ? leftLines[index] : nil)
                        : (index < rightLines.count ? rightLines[index] : nil)
                    let matchingLine = side == .left
                        ? (index < rightLines.count ? rightLines[index] : nil)
                        : (index < leftLines.count ? leftLines[index] : nil)

                    kaleidoscopeStyleLine(
                        line: line,
                        lineNumber: index,
                        matchingLine: matchingLine,
                        side: side
                    )
                }
            }
        }
        .font(.system(.body, design: .monospaced))
    }

    private func lineDiffView(side: Side, movementInfo: MovementInfo) -> some View {
        let blocks = buildLineBlocks(for: side, movementInfo: movementInfo)

        return VStack(alignment: .leading, spacing: 4) {
            if blocks.isEmpty {
                Text("暂无内容")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                ForEach(blocks) { block in
                    lineBlockView(block)
                }
            }
        }
        .font(.system(.body, design: .monospaced))
    }

    private func lineBlockView(_ block: LineBlock) -> some View {
        let colors = lineBlockColors(for: block.style)
        return HStack(alignment: .top, spacing: 8) {
            Text("\(block.lineNumber)")
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
                .font(.caption)
                .padding(.vertical, 4)
                .fixedSize()

            VStack(alignment: .leading, spacing: 2) {
                Text(block.text.isEmpty ? " " : block.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 6)
                    .background(colors.background)
                    .cornerRadius(3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3)
                            .stroke(colors.border, lineWidth: 1)
                    )

                if let annotation = block.annotation {
                    Text(annotation)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
    }

    private func lineBlockColors(for style: LineBlock.Style) -> (background: Color, border: Color) {
        switch style {
        case .equal(let color):
            return (color.opacity(0.35), color.opacity(0.6))
        case .delete:
            return (Color.red.opacity(0.2), Color.red.opacity(0.5))
        case .insert:
            return (Color.green.opacity(0.25), Color.green.opacity(0.55))
        case .movedOut, .movedIn:
            return (Color.orange.opacity(0.25), Color.orange.opacity(0.6))
        }
    }

    private func buildLineBlocks(for side: Side, movementInfo: MovementInfo) -> [LineBlock] {
        guard result.mode == .line else { return [] }

        let chunks = buildLineChunks()
        let leftStartMap = Dictionary(uniqueKeysWithValues: chunks.compactMap { chunk in
            chunk.startLineLeft.map { (chunk.index, $0) }
        })
        let rightStartMap = Dictionary(uniqueKeysWithValues: chunks.compactMap { chunk in
            chunk.startLineRight.map { (chunk.index, $0) }
        })

        var blocks: [LineBlock] = []

        for chunk in chunks {
            switch chunk.change {
            case .equal:
                let startLine = side == .left ? chunk.startLineLeft : chunk.startLineRight
                guard let startLine else { continue }
                for (offset, text) in chunk.lines.enumerated() {
                    blocks.append(
                        LineBlock(
                            lineNumber: startLine + offset,
                            text: text,
                            style: .equal(colorForMatchChunk(text: text, fallbackIndex: chunk.index + offset)),
                            annotation: nil
                        )
                    )
                }
            case .delete:
                guard side == .left, let startLine = chunk.startLineLeft else { continue }
                let annotation: String?
                let style: LineBlock.Style
                if let insertIndex = movementInfo.deleteToInsert[chunk.index], let targetLine = rightStartMap[insertIndex] {
                    style = .movedOut
                    annotation = "移动至文本 2 的第 \(targetLine) 行"
                } else {
                    style = .delete
                    annotation = nil
                }

                for (offset, text) in chunk.lines.enumerated() {
                    blocks.append(
                        LineBlock(
                            lineNumber: startLine + offset,
                            text: text,
                            style: style,
                            annotation: annotation
                        )
                    )
                }
            case .insert:
                guard side == .right, let startLine = chunk.startLineRight else { continue }
                let annotation: String?
                let style: LineBlock.Style
                if let deleteIndex = movementInfo.insertToDelete[chunk.index], let sourceLine = leftStartMap[deleteIndex] {
                    style = .movedIn
                    annotation = "来自文本 1 的第 \(sourceLine) 行"
                } else {
                    style = .insert
                    annotation = nil
                }

                for (offset, text) in chunk.lines.enumerated() {
                    blocks.append(
                        LineBlock(
                            lineNumber: startLine + offset,
                            text: text,
                            style: style,
                            annotation: annotation
                        )
                    )
                }
            }
        }

        return blocks
    }

    private func buildLineChunks() -> [LineChunk] {
        guard result.mode == .line else { return [] }

        var chunks: [LineChunk] = []
        var leftLineNumber = 1
        var rightLineNumber = 1

        for (index, change) in result.diff.changes.enumerated() {
            switch change {
            case .equal(let text, _):
                let lines = splitLineChunkText(text)
                chunks.append(
                    LineChunk(
                        index: index,
                        change: change,
                        lines: lines,
                        startLineLeft: leftLineNumber,
                        startLineRight: rightLineNumber
                    )
                )
                leftLineNumber += lines.count
                rightLineNumber += lines.count
            case .delete(let text, _):
                let lines = splitLineChunkText(text)
                chunks.append(
                    LineChunk(
                        index: index,
                        change: change,
                        lines: lines,
                        startLineLeft: leftLineNumber,
                        startLineRight: nil
                    )
                )
                leftLineNumber += lines.count
            case .insert(let text, _):
                let lines = splitLineChunkText(text)
                chunks.append(
                    LineChunk(
                        index: index,
                        change: change,
                        lines: lines,
                        startLineLeft: nil,
                        startLineRight: rightLineNumber
                    )
                )
                rightLineNumber += lines.count
            }
        }

        return chunks
    }

    private func splitLineChunkText(_ text: String) -> [String] {
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        if normalized.isEmpty {
            return [""]
        }
        return normalized.components(separatedBy: "\n")
    }

    @ViewBuilder
    private func kaleidoscopeStyleLine(
        line: String?,
        lineNumber: Int,
        matchingLine: String?,
        side: Side
    ) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("\(lineNumber + 1)")
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
                .font(.caption)
                .padding(.vertical, 4)
                .fixedSize()

            if let line {
                lineContent(line: line, matchingLine: matchingLine, side: side)
            } else {
                missingLinePlaceholder(for: side)
            }
        }
    }

    @ViewBuilder
    private func lineContent(line: String, matchingLine: String?, side: Side) -> some View {
        if let matchingLine {
            switch result.mode {
            case .character:
                tokenizedLineDiff(line: line, matchingLine: matchingLine, mode: .character, side: side)
            case .word:
                tokenizedLineDiff(line: line, matchingLine: matchingLine, mode: .word, side: side)
            case .line:
                changedLineBlock(line: line, side: side)
            }
        } else {
            changedLineBlock(line: line, side: side)
        }
    }

    @ViewBuilder
    private func changedLineBlock(line: String, side: Side) -> some View {
        Text(line.isEmpty ? " " : line)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(changeBackground(for: side))
            .cornerRadius(3)
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(changeBorder(for: side), lineWidth: 1)
            )
    }

    @ViewBuilder
    private func missingLinePlaceholder(for side: Side) -> some View {
        Text(side == .left ? "（仅存在于文本 2）" : "（仅存在于文本 1）")
            .font(.caption)
            .italic()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(changeBackground(for: side).opacity(0.6))
            .cornerRadius(3)
    }

    private func changeBackground(for side: Side) -> Color {
        side == .left ? Color.red.opacity(0.2) : Color.green.opacity(0.3)
    }

    private func changeBorder(for side: Side) -> Color {
        side == .left ? Color.red.opacity(0.5) : Color.green.opacity(0.6)
    }

    private func mismatchHighlight(for side: Side) -> Color {
        side == .left ? Color.red.opacity(0.35) : Color.green.opacity(0.35)
    }

    private func colorForMatchChunk(text: String, fallbackIndex: Int) -> Color {
        guard !matchColorPalette.isEmpty else { return Color.gray.opacity(0.3) }
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.isEmpty {
            return matchColorPalette[fallbackIndex % matchColorPalette.count]
        }

        var hash: Int = 0
        for scalar in normalized.unicodeScalars {
            hash = (hash &* 31 &+ Int(scalar.value)) & 0x7fffffff
        }

        return matchColorPalette[hash % matchColorPalette.count]
    }

    private func tokenizedLineDiff(line: String, matchingLine: String, mode: ComparisonMode, side: Side) -> some View {
        let diff = DiffEngine.compare(line, matchingLine, mode: mode)
        let attributed = highlightedString(from: diff, side: side)

        return Text(attributed)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(Color.gray.opacity(0.08))
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(changeBorder(for: side), lineWidth: 1)
            )
    }

    private func tokenText(for change: DiffResult.Change, side: Side) -> String? {
        switch change {
        case .equal(let text, _):
            return text
        case .delete(let text, _):
            return side == .left ? text : nil
        case .insert(let text, _):
            return side == .right ? text : nil
        }
    }

    private func tokenBackground(for change: DiffResult.Change, chunkIndex: Int, side: Side) -> Color {
        switch change {
        case .equal(let text, _):
            return colorForMatchChunk(text: text, fallbackIndex: chunkIndex).opacity(0.6)
        case .delete, .insert:
            return mismatchHighlight(for: side)
        }
    }

    private func highlightedString(from diff: DiffResult, side: Side) -> AttributedString {
        var attributed = AttributedString()
        for (index, change) in diff.changes.enumerated() {
            guard let segmentText = tokenText(for: change, side: side), !segmentText.isEmpty else {
                continue
            }

            var segment = AttributedString(segmentText)
            var container = AttributeContainer()
            container[AttributeScopes.SwiftUIAttributes.BackgroundColorAttribute.self] = tokenBackground(for: change, chunkIndex: index, side: side)
            container[AttributeScopes.SwiftUIAttributes.ForegroundColorAttribute.self] = Color.primary
            segment.mergeAttributes(container)
            attributed += segment
        }

        if attributed.characters.isEmpty {
            return AttributedString(" ")
        }

        return attributed
    }

    // MARK: - Footer

    private var footerView: some View {
        VStack(spacing: 8) {
            // Stats
            HStack(spacing: 20) {
                statView(
                    icon: "plus.circle.fill",
                    color: .green,
                    label: "新增",
                    value: "\(result.diff.addedCount)"
                )

                statView(
                    icon: "minus.circle.fill",
                    color: .red,
                    label: "删除",
                    value: "\(result.diff.removedCount)"
                )

                statView(
                    icon: "equal.circle.fill",
                    color: .blue,
                    label: "未变",
                    value: "\(result.diff.unchangedCount)"
                )

                Spacer()

                Text("模式: \(result.mode.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(result.timestamp.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Action buttons
            HStack {
                Button("重置") {
                    store.resetState()
                    ComparisonWindow.close()
                }

                Spacer()

                Button("保存到历史") {
                    // Already saved automatically
                }
                .disabled(true)

                Button("新建比较") {
                    store.resetState()
                    ComparisonWindow.close()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Helper Views

    private func statView(icon: String, color: Color, label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
            Text(label + ":")
                .font(.caption)
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
        }
    }

    private var similarityColor: Color {
        let percent = result.diff.similarityPercent
        if percent >= 80 {
            return .green
        } else if percent >= 50 {
            return .orange
        } else {
            return .red
        }
    }

    // MARK: - Actions

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
