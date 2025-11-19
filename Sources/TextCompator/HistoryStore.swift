import Foundation

/// Manages comparison history with configurable retention policies
@MainActor
final class HistoryStore: ObservableObject {

    // MARK: - Published Properties

    @Published var comparisons: [ComparisonResult] = []
    @Published var retentionPolicy: HistoryRetentionPolicy

    // MARK: - Storage

    private let storageURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Initialization

    init(retentionPolicy: HistoryRetentionPolicy = .default) {
        self.retentionPolicy = retentionPolicy

        // Set up storage location
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("com.textcompator.TextCompator", isDirectory: true)
        self.storageURL = appFolder.appendingPathComponent("comparison_history.json")

        // Create directory if needed
        try? FileManager.default.createDirectory(at: appFolder, withIntermediateDirectories: true)

        // Load existing history
        loadHistory()

        // Apply retention policy on startup
        applyRetentionPolicy()
    }

    // MARK: - Public Methods

    /// Add a new comparison result to history
    func addComparison(_ result: ComparisonResult) {
        comparisons.insert(result, at: 0)  // Most recent first
        applyRetentionPolicy()
        saveHistory()
    }

    /// Clear all history
    func clearAll() {
        comparisons = []  // 直接赋值空数组，触发@Published更新
        saveHistory()
    }

    /// Delete a specific comparison
    func deleteComparison(_ result: ComparisonResult) {
        comparisons.removeAll { $0.id == result.id }
        saveHistory()
    }

    /// Delete comparisons older than specified days
    func deleteOlderThan(days: Int) {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        comparisons.removeAll { $0.timestamp < cutoffDate }
        saveHistory()
    }

    /// Update retention policy and apply it
    func updateRetentionPolicy(_ policy: HistoryRetentionPolicy) {
        self.retentionPolicy = policy
        applyRetentionPolicy()
        saveHistory()
    }

    /// Get most recent comparison
    var latestComparison: ComparisonResult? {
        comparisons.first
    }

    /// Get comparisons from today
    var todayComparisons: [ComparisonResult] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return comparisons.filter { calendar.startOfDay(for: $0.timestamp) == today }
    }

    /// Get comparisons grouped by date
    var groupedByDate: [(date: Date, comparisons: [ComparisonResult])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: comparisons) { comparison in
            calendar.startOfDay(for: comparison.timestamp)
        }
        return grouped.map { (date: $0.key, comparisons: $0.value) }
            .sorted { $0.date > $1.date }
    }

    // MARK: - Private Methods

    private func loadHistory() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            comparisons = []
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            comparisons = try decoder.decode([ComparisonResult].self, from: data)
        } catch {
            print("Failed to load history: \(error.localizedDescription)")
            comparisons = []
        }
    }

    private func saveHistory() {
        do {
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(comparisons)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            print("Failed to save history: \(error.localizedDescription)")
        }
    }

    /// Apply retention policy to trim history
    private func applyRetentionPolicy() {
        var toKeep = comparisons

        // Apply max count limit
        if toKeep.count > retentionPolicy.maxCount {
            toKeep = Array(toKeep.prefix(retentionPolicy.maxCount))
        }

        // Apply max age limit
        let cutoffDate = Calendar.current.date(
            byAdding: .day,
            value: -retentionPolicy.maxAgeDays,
            to: Date()
        )!
        toKeep = toKeep.filter { $0.timestamp >= cutoffDate }

        // Update if changed
        if toKeep.count != comparisons.count {
            comparisons = toKeep
        }
    }

    // MARK: - Statistics

    /// Get total number of comparisons in history
    var totalCount: Int {
        comparisons.count
    }

    /// Get average similarity across all comparisons
    var averageSimilarity: Double {
        guard !comparisons.isEmpty else { return 0 }
        let sum = comparisons.reduce(0.0) { $0 + $1.diff.similarityPercent }
        return sum / Double(comparisons.count)
    }

    /// Get most common comparison mode
    var mostCommonMode: ComparisonMode? {
        let modes = comparisons.map { $0.mode }
        let grouped = Dictionary(grouping: modes) { $0 }
        return grouped.max(by: { $0.value.count < $1.value.count })?.key
    }
}
