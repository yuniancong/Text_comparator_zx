# Text_Compator 📊

**Compare text selections instantly from your macOS menubar**

Tiny macOS 15+ menubar app that lets you capture and compare two text selections with keyboard shortcuts. Perfect for comparing code snippets, text variations, or any two pieces of text side-by-side.

![Text_Compator Screenshot](docs/screenshot.png)

## ✨ Features

- **Keyboard Shortcuts**: Capture text with ⌘⇧1 (first selection) and ⌘⇧2 (second selection)
- **Optional Auto-Copy**: Automatically copy selected text to clipboard when capturing (configurable)
- **Three Comparison Modes**:
  - **Character-level**: Detailed character-by-character comparison
  - **Word-level**: Compare word by word for better readability
  - **Line-level**: Perfect for code and multi-line text
- **Visual Diff Window**: Beautiful side-by-side comparison with similarity percentage and change statistics
- **History Management**: Keep track of previous comparisons with configurable retention policies
  - Set maximum number of stored comparisons (10, 25, 50, 100, 200)
  - Set maximum age (1 day, 7 days, 30 days, 90 days, 1 year)
- **Menubar Integration**: Persistent menubar icon showing capture state
  - Empty boxes: Ready for first capture
  - Half-filled: First text captured
  - Comparing: Processing comparison
  - Checkmark: Comparison complete
- **Auto-update** via Sparkle
- **Launch at Login** option

## 🚀 How It Works

1. **First Capture**: Select any text, press ⌘⇧1
   - If auto-copy is enabled, it will automatically copy the selection
   - Otherwise, copy manually with ⌘C before pressing the shortcut
2. **Second Capture**: Select another piece of text, press ⌘⇧2
3. **View Results**: A comparison window automatically opens showing:
   - Side-by-side view of both texts
   - Similarity percentage with color coding
   - Detailed statistics (added, removed, unchanged)
   - Copy buttons for each text
4. **History**: Access previous comparisons from the menubar menu

## 📦 Installation

### From Releases (Recommended)

Download the latest `TextCompator-<version>.zip` from [GitHub Releases](#)

### Build from Source

```bash
# Clone the repository
git clone https://github.com/yourusername/Text_Compator.git
cd Text_Compator/CodexBar-main

# Build
swift build -c release

# Package the app
./Scripts/package_app.sh

# Open the app
open TextCompator.app
```

**Requirements:**
- macOS 15+ (Sequoia or later)
- Xcode 16+ (for building from source)

## ⚙️ Settings

Access settings from the menubar menu:

- **Default Comparison Mode**: Choose between Character, Word, or Line comparison
- **Auto-copy to clipboard**: Automatically copy selected text when pressing shortcuts
- **Show line numbers**: Display line numbers in comparison window
- **History retention**: Configure how long to keep comparison history
- **Launch at login**: Start Text_Compator automatically when you log in

## 🔒 Privacy

Text_Compator is **100% local** and **offline**:
- No data is sent to any server
- All comparisons happen on your Mac
- History is stored locally in `~/Library/Application Support/com.textcompator.TextCompator/`
- No tracking, no analytics

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘⇧1 | Capture first text selection |
| ⌘⇧2 | Capture second text selection |

## 🛠️ Build & Development

```bash
# Debug build
swift build

# Release build
swift build -c release

# Run tests
swift test

# Package app
./Scripts/package_app.sh release

# Code formatting
swiftformat .
swiftlint
```

## 📄 License

Text_Compator is built on the [CodexBar](https://github.com/steipete/CodexBar) framework by Peter Steinberger.

## 🙏 Credits

- Built on CodexBar framework by [Peter Steinberger](https://steipete.me)
- Uses [Sparkle](https://sparkle-project.org/) for auto-updates
- Comparison engine uses Swift's native `CollectionDifference` API

## 🐛 Issues & Feedback

Found a bug or have a feature request? Please open an issue on [GitHub Issues](#).

---

**Note**: This app requires Accessibility permissions if using auto-copy features. You'll be prompted to grant these permissions on first use.
