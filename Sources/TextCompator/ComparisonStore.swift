import Combine
import Foundation

@MainActor
final class ComparisonStore: ObservableObject {

    // MARK: - Published Properties

    @Published var captureState: CaptureState = .idle
    @Published var currentResult: ComparisonResult?
    @Published var comparisonMode: ComparisonMode = .line
    @Published var isProcessing: Bool = false
    @Published var lastError: String?

    // MARK: - Sub-stores

    let historyStore: HistoryStore
    let captureManager: TextCaptureManager

    // MARK: - Private State

    private var firstCapturedText: String?
    private var cancellables = Set<AnyCancellable>()
    private var isRecordingShortcut = false

    // MARK: - Settings (injected)

    private let settings: SettingsStore

    // MARK: - Initialization

    init(historyStore: HistoryStore = HistoryStore(), settings: SettingsStore) {
        self.historyStore = historyStore
        self.captureManager = TextCaptureManager()
        self.settings = settings

        setupCaptureHandlers()
        bindSettings()
        observeShortcutRecording()
    }

    // MARK: - Public Methods

    /// Start the capture workflow
    func startCapture() {
        resetState()
        captureState = .idle
    }

    /// Handle first text capture
    func handleFirstCapture(text: String) {
        guard !isRecordingShortcut else { return }
        guard !text.isEmpty else {
            lastError = "Captured text is empty"
            return
        }

        // 如果之前已经完成过对比，自动重置状态开始新的对比
        if case .completed = captureState {
            resetState()
        }

        firstCapturedText = text
        captureState = .firstCaptured(text)
        lastError = nil
    }

    /// Handle second text capture and trigger comparison
    func handleSecondCapture(text: String) {
        guard !isRecordingShortcut else { return }
        guard let first = firstCapturedText, !text.isEmpty else {
            lastError = "Invalid capture state or empty text"
            return
        }

        // Start comparison
        performComparison(text1: first, text2: text)
    }

    /// Perform comparison with current mode
    private func performComparison(text1: String, text2: String) {
        isProcessing = true
        captureState = .comparing
        lastError = nil

        // Snapshot the inputs we need while we're still on the main actor
        let mode = comparisonMode

        // Run comparison in background to keep UI responsive
        Task.detached(priority: .userInitiated) { [text1, text2, mode] in
            let diffResult = DiffEngine.compare(text1, text2, mode: mode)
            let result = ComparisonResult(text1: text1, text2: text2, diff: diffResult, mode: mode)

            await MainActor.run { [weak self] in
                guard let self = self else { return }
                self.currentResult = result
                self.captureState = .completed(result)
                self.isProcessing = false

                // Add to history
                self.historyStore.addComparison(result)

                // Show comparison window
                self.showComparisonWindow(result: result)
            }
        }
    }

    /// Reset to initial state
    func resetState() {
        firstCapturedText = nil
        currentResult = nil
        captureState = .idle
        lastError = nil
        isProcessing = false
    }

    /// Change comparison mode and re-compare if we have a result
    func changeComparisonMode(_ mode: ComparisonMode) {
        comparisonMode = mode

        // If we have a completed comparison, re-run with new mode
        if case .completed(let result) = captureState {
            performComparison(text1: result.text1, text2: result.text2)
        }
    }

    /// Manually trigger comparison with provided texts
    func compareTexts(text1: String, text2: String, mode: ComparisonMode? = nil) {
        if let mode = mode {
            comparisonMode = mode
        }
        performComparison(text1: text1, text2: text2)
    }

    /// Show comparison window (to be implemented)
    private func showComparisonWindow(result: ComparisonResult) {
        // This will open the ComparisonWindow
        ComparisonWindow.show(result: result, store: self)
    }

    // MARK: - Private Setup

    private func setupCaptureHandlers() {
        // Set up capture manager callbacks
        captureManager.onFirstCapture = { [weak self] text in
            Task { @MainActor in
                self?.handleFirstCapture(text: text)
            }
        }

        captureManager.onSecondCapture = { [weak self] text in
            Task { @MainActor in
                self?.handleSecondCapture(text: text)
            }
        }

        // Register keyboard shortcuts with current configuration
        captureManager.registerHotKeys(with: settings.shortcutConfiguration)
    }

    private func bindSettings() {
        captureManager.autoCopyToClipboard = settings.autoCopyToClipboard

        // Observe auto-copy setting
        settings.$autoCopyToClipboard
            .sink { [weak self] enabled in
                self?.captureManager.autoCopyToClipboard = enabled
            }
            .store(in: &cancellables)

        // Observe retention policy changes
        settings.$historyRetentionPolicy
            .sink { [weak self] policy in
                self?.historyStore.updateRetentionPolicy(policy)
            }
            .store(in: &cancellables)

        // Observe shortcut configuration changes
        settings.$shortcutConfiguration
            .sink { [weak self] config in
                self?.captureManager.registerHotKeys(with: config)
            }
            .store(in: &cancellables)
    }

    private func observeShortcutRecording() {
        NotificationCenter.default.publisher(for: .shortcutRecordingStarted)
            .sink { [weak self] _ in
                guard let self else { return }
                self.isRecordingShortcut = true
                self.captureManager.unregisterHotKeys()
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .shortcutRecordingEnded)
            .sink { [weak self] _ in
                guard let self else { return }
                self.isRecordingShortcut = false
                self.captureManager.registerHotKeys(with: self.settings.shortcutConfiguration)
            }
            .store(in: &cancellables)

        // Re-register shortcuts after app fully launches
        NotificationCenter.default.publisher(for: NSNotification.Name("AppDidFullyLaunch"))
            .sink { [weak self] _ in
                guard let self else { return }
                self.captureManager.registerHotKeys(with: self.settings.shortcutConfiguration)
            }
            .store(in: &cancellables)
    }

}
