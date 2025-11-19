import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class SettingsStore: ObservableObject {

    // MARK: - Text Compator Settings

    @AppStorage("autoCopyToClipboard") private var storedAutoCopyToClipboard: Bool = false
    @Published var autoCopyToClipboard: Bool {
        didSet { storedAutoCopyToClipboard = autoCopyToClipboard }
    }

    @Published var historyRetentionPolicy: HistoryRetentionPolicy {
        didSet { saveRetentionPolicy() }
    }

    @Published var shortcutConfiguration: ShortcutConfiguration {
        didSet { saveShortcutConfiguration() }
    }

    @AppStorage("defaultComparisonMode") var defaultComparisonMode: ComparisonMode = .line

    @AppStorage("showLineNumbers") var showLineNumbers: Bool = true

    @AppStorage("launchAtLogin") var launchAtLogin: Bool = false {
        didSet { LaunchAtLoginManager.setEnabled(self.launchAtLogin) }
    }

    /// Hidden toggle to reveal debug-only menu items
    @AppStorage("debugMenuEnabled") var debugMenuEnabled: Bool = false

    // MARK: - Initialization

    init(userDefaults: UserDefaults = .standard) {
        // Initialize autoCopyToClipboard first (before accessing storedAutoCopyToClipboard)
        self.autoCopyToClipboard = false

        // Load retention policy from UserDefaults
        if let policyData = userDefaults.data(forKey: "historyRetentionPolicy"),
           let policy = try? JSONDecoder().decode(HistoryRetentionPolicy.self, from: policyData) {
            self.historyRetentionPolicy = policy
        } else {
            self.historyRetentionPolicy = .default
        }

        // Load shortcut configuration from UserDefaults
        if let shortcutData = userDefaults.data(forKey: "shortcutConfiguration"),
           let config = try? JSONDecoder().decode(ShortcutConfiguration.self, from: shortcutData) {
            self.shortcutConfiguration = config
        } else {
            self.shortcutConfiguration = .default
        }

        // Now set autoCopyToClipboard from stored value
        self.autoCopyToClipboard = userDefaults.bool(forKey: "autoCopyToClipboard")

        LaunchAtLoginManager.setEnabled(self.launchAtLogin)

        // Debug environment variable support
        if ProcessInfo.processInfo.environment["TEXTCOMPATOR_DEBUG"] == "1" {
            self.debugMenuEnabled = true
        }
    }

    // MARK: - Private Methods

    private func saveRetentionPolicy() {
        if let data = try? JSONEncoder().encode(historyRetentionPolicy) {
            UserDefaults.standard.set(data, forKey: "historyRetentionPolicy")
        }
    }

    private func saveShortcutConfiguration() {
        if let data = try? JSONEncoder().encode(shortcutConfiguration) {
            UserDefaults.standard.set(data, forKey: "shortcutConfiguration")
        }
    }
}

enum LaunchAtLoginManager {
    @MainActor
    static func setEnabled(_ enabled: Bool) {
        guard #available(macOS 13, *) else { return }
        let service = SMAppService.mainApp
        if enabled {
            try? service.register()
        } else {
            try? service.unregister()
        }
    }
}
