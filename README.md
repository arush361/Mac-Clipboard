# Clipboard History for macOS

A lightweight, privacy-conscious clipboard history manager built natively for macOS using Swift and SwiftUI. Access multiple clipboard entries instantly with a beautiful Spotlight-like interface.

## 🌟 Features

### Core Features
- **Clipboard History Tracking**: Automatically stores the last 50-100 copied items (configurable)
- **Quick Access**: Invoke with keyboard shortcut (default: ⌘⇧V)
- **Smart Search**: Filter clipboard items with real-time search
- **Type Detection**: Automatically detects text, URLs, images, file paths, emails, and phone numbers
- **Pin Important Items**: Keep frequently used items at the top
- **Beautiful UI**: Modern, minimal interface matching macOS design language

### Modern Features
- **Smart Preview**: Visual previews with type indicators
- **Dark/Light Mode**: Automatic appearance matching
- **Menu Bar Integration**: Quick access to recent items
- **Keyboard Navigation**: Full keyboard control with arrow keys
- **Privacy-First**: All data stored locally by default

## 🚀 Quick Start

### Prerequisites
- macOS Sonoma (14.0) or newer
- Xcode 15.0+ for building from source

### Installation

#### Option 1: Download Pre-built App (.dmg)

1. **Download the latest release**:
   - Download `ClipboardHistory.dmg` from the releases page
   - Double-click to mount the disk image
   - Drag "Clipboard History" to your Applications folder
   - Eject the disk image

2. **First Launch**:
   - Open "Clipboard History" from Applications
   - Grant accessibility permission when prompted
   - The app will appear in your menu bar

#### Option 2: Build from Source

1. **Clone the repository**:
   ```bash
   git clone https://github.com/yourusername/clipboard-history-macos.git
   cd clipboard-history-macos
   ```

2. **Quick Build & Install**:
   ```bash
   ./build.sh setup          # Setup development environment
   ./build.sh build-dmg      # Create installable .dmg file
   ```

3. **Manual Xcode Build**:
   ```bash
   open ClipboardHistory.xcodeproj
   ```
   - Select your development team in the project settings
   - Build and run the project (⌘R)

### First Launch Setup

1. **Grant Accessibility Permission**:
   - The app will prompt for accessibility permissions
   - Go to System Preferences > Security & Privacy > Privacy > Accessibility
   - Add and enable "Clipboard History"

2. **Start Using**:
   - Copy something to test the clipboard monitoring
   - Press ⌘⇧V to open the clipboard history overlay
   - Use arrow keys to navigate, Enter to paste

## 📋 Usage

### Basic Operations

- **Open Clipboard History**: Press ⌘⇧V (configurable)
- **Search Items**: Type in the search box to filter items
- **Select Item**: Use arrow keys or click to select
- **Paste Item**: Press Enter or double-click to paste
- **Pin Item**: Click the pin icon or right-click → Pin
- **Delete Item**: Click trash icon or press ⌘⌫

### Menu Bar Features

- **Recent Items**: Access last 5 items directly from menu bar
- **Quick Actions**: Clear history, open preferences
- **Status Monitoring**: See clipboard monitoring status

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘⇧V | Open clipboard history |
| ↑↓ | Navigate items |
| ⏎ | Paste selected item |
| ⎋ | Close overlay |
| ⌘⌫ | Delete selected item |
| ⌘P | Pin/unpin item |
| ⌘F | Focus search |

## ⚙️ Configuration

### Preferences

Access preferences via menu bar → Preferences or ⌘, when overlay is open.

#### General Settings
- **History Size**: 25-500 items (default: 100)
- **Launch at Login**: Auto-start with macOS
- **Show in Dock**: Control dock icon visibility
- **Sound Effects**: Enable/disable audio feedback

#### Keyboard Shortcuts
- **Global Shortcut**: Customize the main hotkey
- **Preset Options**: Choose from common combinations
- **Custom Recording**: Record your own key combination

#### Privacy & Security
- **Exclude Apps**: Block clipboard monitoring from password managers
- **Clear on Logout**: Auto-clear history for privacy
- **Local Storage**: All data remains on your device

#### Advanced Options
- **Polling Interval**: Adjust clipboard monitoring frequency
- **Debug Logging**: Enable for troubleshooting
- **Beta Features**: Access experimental functionality

## 🔒 Privacy & Security

### Data Protection
- **Local Storage Only**: No cloud sync by default
- **Excluded Apps**: Automatically excludes password managers:
  - Keychain Access
  - 1Password
  - Bitwarden
  - (Configurable in preferences)

### Security Features
- **Sandboxed**: Runs in macOS app sandbox
- **Minimal Permissions**: Only requires accessibility for global shortcuts
- **Auto-Cleanup**: Removes old items automatically
- **Optional Encryption**: Experimental keychain encryption

## 🛠️ Technical Details

### Architecture
- **Language**: Swift 5.0+
- **UI Framework**: SwiftUI
- **Storage**: JSON files + UserDefaults backup
- **Monitoring**: NSPasteboard polling with change count detection
- **Shortcuts**: Carbon Event Manager for global hotkeys

### Performance
- **Memory Usage**: <50MB when idle
- **Response Time**: <100ms overlay popup
- **Battery Impact**: Minimal with optimized polling

### File Structure
```
ClipboardHistory/
├── ClipboardHistoryApp.swift          # Main app entry point
├── Models/
│   └── ClipboardItem.swift           # Data model for clipboard items
├── Managers/
│   ├── ClipboardManager.swift        # Core clipboard monitoring
│   ├── StorageManager.swift          # Data persistence
│   └── KeyboardShortcutManager.swift # Global hotkey handling
├── Views/
│   ├── OverlayWindow.swift           # Main overlay interface
│   ├── ClipboardItemView.swift       # Individual item display
│   ├── ContentView.swift             # Main window (hidden)
│   └── PreferencesView.swift         # Settings interface
├── Assets.xcassets/                  # App icons and colors
├── Info.plist                       # App configuration
└── ClipboardHistory.entitlements    # Sandbox permissions
```

## 🧪 Development

### Building from Source

1. **Requirements**:
   - Xcode 15.0+
   - macOS Sonoma development target
   - Valid Apple Developer account (for distribution)

2. **Setup**:
   ```bash
   git clone https://github.com/yourusername/clipboard-history-macos.git
   cd clipboard-history-macos
   open ClipboardHistory.xcodeproj
   ```

3. **Configuration**:
   - Update bundle identifier in project settings
   - Select your development team
   - Configure code signing

### Code Style
- Follow Swift API Design Guidelines
- Use SwiftUI best practices
- Comprehensive documentation with JSDoc-style comments
- Modern Swift features (async/await, SwiftUI, etc.)

### Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature-name`
3. Make your changes with tests
4. Commit with descriptive messages
5. Push and create a pull request

## 📖 API Reference

### ClipboardManager
Main clipboard monitoring and management class.

```swift
// Start monitoring clipboard
ClipboardManager.shared.startMonitoring()

// Add item manually
let item = ClipboardItem(content: "Hello World", type: .text)
ClipboardManager.shared.addClipboardItem(item)

// Copy item back to clipboard
ClipboardManager.shared.copyToClipboard(item)
```

### ClipboardItem
Data model representing a clipboard entry.

```swift
struct ClipboardItem {
    let id: UUID
    let content: String
    let type: ClipboardItemType
    let timestamp: Date
    let sourceApp: String?
    var isPinned: Bool
}
```

### KeyboardShortcutManager
Global hotkey registration and management.

```swift
// Register default shortcut
KeyboardShortcutManager.shared.registerShortcut()

// Update to custom shortcut
KeyboardShortcutManager.shared.updateShortcut(
    keyCode: UInt32(kVK_ANSI_V),
    modifierFlags: [.command, .shift]
)
```

## 🐛 Troubleshooting

### Common Issues

#### Keyboard Shortcut Not Working
1. Check accessibility permissions in System Preferences
2. Verify shortcut isn't conflicting with other apps
3. Try a different key combination in preferences

#### Clipboard Not Monitoring
1. Ensure the app is running (check menu bar)
2. Grant accessibility permissions
3. Check excluded apps list in preferences

#### High CPU Usage
1. Increase polling interval in Advanced preferences
2. Check for apps generating excessive clipboard activity
3. Restart the app to reset monitoring

#### Items Not Appearing
1. Verify clipboard monitoring is active
2. Check if source app is in excluded list
3. Ensure content isn't too large (>10MB limit)

### Debug Mode
Enable debug logging in Preferences > Advanced > Enable debug logging for detailed troubleshooting information.

### Log Files
Access logs via Preferences > Advanced > Open Log Files or manually at:
```
~/Library/Logs/ClipboardHistory/
```

## 📝 Changelog

### Version 1.0.0 (Current)
- Initial release
- Core clipboard history functionality
- Spotlight-like overlay interface
- Menu bar integration
- Keyboard shortcut support
- Privacy and security features
- Comprehensive preferences

### Roadmap
- [ ] iCloud sync (optional)
- [ ] Smart paste formatting
- [ ] AI-powered content detection
- [ ] Clipboard sharing between devices
- [ ] Plugin system for extensions
- [ ] Advanced search with regex
- [ ] Clipboard templates/snippets

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Built with love for the macOS community
- Inspired by Spotlight and other great Mac utilities
- Uses SF Symbols for consistent iconography
- Thanks to all beta testers and contributors

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/clipboard-history-macos/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/clipboard-history-macos/discussions)
- **Email**: your.email@example.com

---

**Made with ❤️ for macOS**
