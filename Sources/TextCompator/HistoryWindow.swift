import AppKit
import SwiftUI

/// Window for displaying comparison history
@MainActor
final class HistoryWindow: NSObject {

    private static var currentWindow: NSWindow?

    /// Show history window
    @MainActor
    static func show(store: ComparisonStore) {
        // Close existing window if any
        currentWindow?.close()

        // Create content view
        let contentView = HistoryView(store: store)

        // Create window
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 500),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )

        window.title = "历史记录"
        window.contentView = NSHostingView(rootView: contentView)
        window.center()
        window.setFrameAutosaveName("TextComparatorHistoryWindow")
        window.makeKeyAndOrderFront(nil)
        window.isReleasedWhenClosed = false

        currentWindow = window
    }

    /// Close history window
    @MainActor
    static func close() {
        currentWindow?.close()
        currentWindow = nil
    }
}

// MARK: - History View

struct HistoryView: View {
    @ObservedObject var store: ComparisonStore
    @State private var selectedComparison: ComparisonResult?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView

            Divider()

            // Content
            if store.historyStore.comparisons.isEmpty {
                emptyView
            } else {
                historyList
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("历史记录")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("共 \(store.historyStore.totalCount) 条记录")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("清空全部") {
                Task { @MainActor in
                    store.historyStore.clearAll()
                }
            }
            .disabled(store.historyStore.comparisons.isEmpty)

            Button("关闭") {
                HistoryWindow.close()
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Empty State

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("暂无历史记录")
                .font(.title3)
                .foregroundStyle(.secondary)

            Text("使用快捷键捕获文本并比较")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - History List

    private var historyList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(store.historyStore.comparisons) { comparison in
                    historyCard(comparison)
                }
            }
            .padding()
        }
    }

    private func historyCard(_ comparison: ComparisonResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Timestamp
                VStack(alignment: .leading, spacing: 2) {
                    Text(comparison.timestamp.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(comparison.timestamp.formatted(date: .omitted, time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                // Similarity
                Text("\(String(format: "%.1f%%", comparison.diff.similarityPercent))")
                    .font(.headline)
                    .foregroundColor(similarityColor(comparison.diff.similarityPercent))

                // Mode
                Text(comparison.mode.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(4)
            }

            // Stats
            HStack(spacing: 12) {
                statBadge(icon: "plus", color: .green, label: "新增", value: comparison.diff.addedCount)
                statBadge(icon: "minus", color: .red, label: "删除", value: comparison.diff.removedCount)
                statBadge(icon: "equal", color: .blue, label: "未变", value: comparison.diff.unchangedCount)
            }
            .font(.caption2)

            // Text previews
            HStack(spacing: 8) {
                textPreview(comparison.text1, title: "文本 1")
                textPreview(comparison.text2, title: "文本 2")
            }

            // Actions
            HStack {
                Button("查看详情") {
                    ComparisonWindow.show(result: comparison, store: store)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button(action: {
                    store.historyStore.deleteComparison(comparison)
                }) {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
    }

    private func textPreview(_ text: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)

            Text(text.prefix(100))
                .font(.caption)
                .lineLimit(2)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(6)
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(4)
    }

    private func statBadge(icon: String, color: Color, label: String, value: Int) -> some View {
        HStack(spacing: 2) {
            Image(systemName: "\(icon).circle.fill")
                .foregroundColor(color)
            Text("\(label): \(value)")
        }
    }

    private func similarityColor(_ percent: Double) -> Color {
        if percent >= 80 { return .green }
        else if percent >= 50 { return .orange }
        else { return .red }
    }
}
