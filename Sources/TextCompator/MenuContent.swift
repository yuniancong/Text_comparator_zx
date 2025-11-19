import AppKit
import SwiftUI

@MainActor
struct MenuContent: View {
    @ObservedObject var store: ComparisonStore
    @ObservedObject var settings: SettingsStore
    let updater: UpdaterProviding

    private var autoUpdateBinding: Binding<Bool> {
        Binding(
            get: { self.updater.automaticallyChecksForUpdates },
            set: { self.updater.automaticallyChecksForUpdates = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Status section
            statusSection

            Divider()

            // Latest comparison section (if available)
            if let result = store.currentResult {
                comparisonSummarySection(result: result)
                Divider()
            }

            // History section
            historySection

            Divider()

            // Action buttons
            actionButtons

            Divider()

            // Settings menu
            settingsMenu

            // About and Quit
            Button("关于 Text_Compator") {
                showAbout()
            }
            .buttonStyle(.plain)

            Button("退出") { NSApp.terminate(nil) }
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(minWidth: 280, alignment: .leading)
        .foregroundStyle(.primary)
    }

    // MARK: - Status Section

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: statusIcon)
                    .foregroundColor(statusColor)
                Text(store.captureState.statusText)
                    .font(.headline)
            }

            if store.isProcessing {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(height: 16)
            }

            if let error = store.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            // Shortcuts hint
            Text("\(settings.shortcutConfiguration.firstCapture.displayString): 第一次捕获  •  \(settings.shortcutConfiguration.secondCapture.displayString): 第二次捕获")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Comparison Summary

    private func comparisonSummarySection(result: ComparisonResult) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("最新比较")
                .font(.headline)

            HStack {
                Text("相似度:")
                Spacer()
                Text(String(format: "%.1f%%", result.diff.similarityPercent))
                    .fontWeight(.semibold)
                    .foregroundColor(similarityColor(result.diff.similarityPercent))
            }
            .font(.caption)

            HStack {
                statBadge(icon: "plus", color: .green, count: result.diff.addedCount)
                statBadge(icon: "minus", color: .red, count: result.diff.removedCount)
                statBadge(icon: "equal", color: .blue, count: result.diff.unchangedCount)
            }
            .font(.caption2)

            Text(result.timestamp.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)

            Button("查看详情") {
                ComparisonWindow.show(result: result, store: store)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    // MARK: - History Section

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("历史记录")
                    .font(.headline)
                Spacer()
                Text("\(store.historyStore.totalCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if store.historyStore.comparisons.isEmpty {
                Text("暂无比较记录")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                // Show recent comparisons
                ForEach(store.historyStore.comparisons.prefix(3)) { result in
                    Button(action: {
                        ComparisonWindow.show(result: result, store: store)
                    }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("相似度 \(String(format: "%.0f%%", result.diff.similarityPercent))")
                                    .font(.caption)
                                Text(result.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                if store.historyStore.totalCount > 3 {
                    Button("查看全部历史 (\(store.historyStore.totalCount))") {
                        HistoryWindow.show(store: store)
                    }
                    .font(.caption)
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                store.resetState()
            } label: {
                Label("新建比较", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.plain)

            Button {
                Task { @MainActor in
                    store.historyStore.clearAll()
                }
            } label: {
                Label("清空历史", systemImage: "trash")
            }
            .buttonStyle(.plain)
            .disabled(store.historyStore.comparisons.isEmpty)
        }
    }

    // MARK: - Settings Menu

    private var settingsMenu: some View {
        Menu("设置") {
            // Comparison mode
            Menu("默认比较模式") {
                ForEach(ComparisonMode.allCases) { mode in
                    Button {
                        settings.defaultComparisonMode = mode
                    } label: {
                        if settings.defaultComparisonMode == mode {
                            Label(mode.rawValue, systemImage: "checkmark")
                        } else {
                            Text(mode.rawValue)
                        }
                    }
                }
            }

            Divider()

            // Keyboard shortcuts
            Button("自定义快捷键...") {
                ShortcutSettingsWindow.show(settings: settings)
            }

            Divider()

            // Clipboard settings
            Toggle("捕获时自动复制到剪贴板", isOn: $settings.autoCopyToClipboard)

            Toggle("显示行号", isOn: $settings.showLineNumbers)

            Divider()

            // History retention
            Menu("保留历史记录...") {
                ForEach(HistoryRetentionPolicy.default.maxAgeDaysOptions, id: \.self) { days in
                    Button {
                        Task { @MainActor in
                            var policy = settings.historyRetentionPolicy
                            policy.maxAgeDays = days
                            settings.historyRetentionPolicy = policy
                        }
                    } label: {
                        let current = settings.historyRetentionPolicy.maxAgeDays == days
                        if current {
                            Label(daysLabel(days), systemImage: "checkmark")
                        } else {
                            Text(daysLabel(days))
                        }
                    }
                }
            }

            Menu("最大历史记录数...") {
                ForEach(HistoryRetentionPolicy.default.maxCountOptions, id: \.self) { count in
                    Button {
                        Task { @MainActor in
                            var policy = settings.historyRetentionPolicy
                            policy.maxCount = count
                            settings.historyRetentionPolicy = policy
                        }
                    } label: {
                        let current = settings.historyRetentionPolicy.maxCount == count
                        if current {
                            Label("\(count) 条", systemImage: "checkmark")
                        } else {
                            Text("\(count) 条")
                        }
                    }
                }
            }

            Divider()

            // Auto-update settings
            if updater.isAvailable {
                Toggle("自动检查更新", isOn: autoUpdateBinding)
                Button("检查更新...") {
                    updater.checkForUpdates(nil)
                }
            }

            Toggle("登录时启动", isOn: $settings.launchAtLogin)

            Divider()

            // Debug options
            if settings.debugMenuEnabled {
                Button("调试: 测试比较") {
                    store.compareTexts(
                        text1: "Hello World\nThis is a test",
                        text2: "Hello World!\nThis is a demo",
                        mode: .line
                    )
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helper Views

    private func statBadge(icon: String, color: Color, count: Int) -> some View {
        HStack(spacing: 2) {
            Image(systemName: "\(icon).circle.fill")
                .foregroundColor(color)
            Text("\(count)")
        }
    }

    private var statusIcon: String {
        switch store.captureState {
        case .idle:
            return "circle"
        case .firstCaptured:
            return "circle.lefthalf.filled"
        case .comparing:
            return "arrow.triangle.2.circlepath"
        case .completed:
            return "checkmark.circle.fill"
        }
    }

    private var statusColor: Color {
        switch store.captureState {
        case .idle:
            return .secondary
        case .firstCaptured:
            return .orange
        case .comparing:
            return .blue
        case .completed:
            return .green
        }
    }

    private func similarityColor(_ percent: Double) -> Color {
        if percent >= 80 { return .green }
        else if percent >= 50 { return .orange }
        else { return .red }
    }

    private func daysLabel(_ days: Int) -> String {
        if days == 1 { return "1 天" }
        else if days < 30 { return "\(days) 天" }
        else if days == 30 { return "1 个月" }
        else if days == 90 { return "3 个月" }
        else if days == 365 { return "1 年" }
        else { return "\(days) 天" }
    }
}
