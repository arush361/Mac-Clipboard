import SwiftUI
import AppKit

/**
 * ClipboardHistoryApp is the main entry point for the Clipboard History application.
 * Configures the app as a menu bar utility with global keyboard shortcuts.
 *
 * @author GitHub Copilot
 */
@main
struct ClipboardHistoryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var clipboardManager = ClipboardManager.shared
    @StateObject private var keyboardManager = KeyboardShortcutManager.shared
    @State private var overlayWindow: OverlayWindowController?
    
    var body: some Scene {
        Settings {
            PreferencesView()
                .environmentObject(clipboardManager)
                .environmentObject(keyboardManager)
        }
    }
}

/**
 * AppDelegate handles app lifecycle and menu bar setup
 */
class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    private var statusItem: NSStatusItem?
    private var overlayWindowController: OverlayWindowController?
    private let clipboardManager = ClipboardManager.shared
    private let keyboardManager = KeyboardShortcutManager.shared
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("🚀 Clipboard History app launched")
        
        setupMenuBar()
        setupKeyboardShortcuts()
        startClipboardMonitoring()
        
        // Hide dock icon and main window since we're a menu bar app
        NSApp.setActivationPolicy(.accessory)
        
        // Close any default windows that might open
        if let window = NSApp.windows.first {
            window.close()
        }
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        print("👋 Clipboard History app terminating")
        clipboardManager.stopMonitoring()
        keyboardManager.unregisterShortcut()
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showClipboardHistory()
        return true
    }
    
    /**
     * Sets up the menu bar status item and menu
     */
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem?.button {
            // Use SF Symbol for the menu bar icon
            button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard History")
            button.image?.isTemplate = true
            button.toolTip = "Clipboard History - ⌘⇧V to open"
        }
        
        let menu = NSMenu()
        
        // Show History item
        let showHistoryItem = NSMenuItem(title: "Show Clipboard History", action: #selector(showClipboardHistory), keyEquivalent: "")
        showHistoryItem.target = self
        menu.addItem(showHistoryItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Recent items (dynamic)
        updateRecentItemsMenu(menu)
        
        menu.addItem(NSMenuItem.separator())
        
        // Clear History
        let clearHistoryItem = NSMenuItem(title: "Clear History", action: #selector(clearHistory), keyEquivalent: "")
        clearHistoryItem.target = self
        menu.addItem(clearHistoryItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Preferences
        let preferencesItem = NSMenuItem(title: "Preferences...", action: #selector(showPreferences), keyEquivalent: ",")
        preferencesItem.target = self
        menu.addItem(preferencesItem)
        
        // About
        let aboutItem = NSMenuItem(title: "About Clipboard History", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(title: "Quit Clipboard History", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)
        
        statusItem?.menu = menu
        
        // Update menu every time it's opened
        menu.delegate = self
    }
    
    /**
     * Updates the recent items section of the menu
     * @param menu The NSMenu to update
     */
    private func updateRecentItemsMenu(_ menu: NSMenu) {
        // Remove existing recent items (between separators)
        let separatorIndices = menu.items.enumerated().compactMap { index, item in
            item.isSeparatorItem ? index : nil
        }
        
        if separatorIndices.count >= 2 {
            let startIndex = separatorIndices[0] + 1
            let endIndex = separatorIndices[1]
            
            for _ in startIndex..<endIndex {
                menu.removeItem(at: startIndex)
            }
        }
        
        // Add recent items
        let recentItems = Array(clipboardManager.clipboardItems.prefix(5))
        
        if recentItems.isEmpty {
            let noItemsItem = NSMenuItem(title: "No recent items", action: nil, keyEquivalent: "")
            noItemsItem.isEnabled = false
            menu.insertItem(noItemsItem, at: 2)
        } else {
            for (index, item) in recentItems.enumerated() {
                let menuItem = NSMenuItem(title: item.preview, action: #selector(pasteRecentItem(_:)), keyEquivalent: "")
                menuItem.target = self
                menuItem.tag = index
                menuItem.toolTip = item.content
                
                // Add type icon
                if let image = NSImage(systemSymbolName: item.type.icon, accessibilityDescription: item.type.displayName) {
                    image.size = NSSize(width: 16, height: 16)
                    menuItem.image = image
                }
                
                // Show pinned status
                if item.isPinned {
                    menuItem.title = "📌 " + menuItem.title
                }
                
                menu.insertItem(menuItem, at: 2 + index)
            }
        }
    }
    
    /**
     * Sets up global keyboard shortcuts
     */
    private func setupKeyboardShortcuts() {
        // Check accessibility permissions
        if !keyboardManager.checkAccessibilityPermissions() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.showAccessibilityAlert()
            }
        } else {
            keyboardManager.registerShortcut()
        }
        
        // Set up shortcut callback
        keyboardManager.onShortcutTriggered = { [weak self] in
            self?.showClipboardHistory()
        }
    }
    
    /**
     * Starts clipboard monitoring
     */
    private func startClipboardMonitoring() {
        clipboardManager.startMonitoring()
    }
    
    // MARK: - Menu Actions
    
    @objc private func showClipboardHistory() {
        print("📋 Showing clipboard history overlay")
        
        if overlayWindowController == nil {
            overlayWindowController = OverlayWindowController()
        }
        
        overlayWindowController?.showWindow(nil)
        overlayWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc private func pasteRecentItem(_ sender: NSMenuItem) {
        let index = sender.tag
        guard index < clipboardManager.clipboardItems.count else { return }
        
        let item = clipboardManager.clipboardItems[index]
        clipboardManager.copyToClipboard(item)
        
        // Simulate paste command
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.simulatePaste()
        }
    }
    
    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear Clipboard History"
        alert.informativeText = "This will remove all clipboard items except pinned ones. This action cannot be undone."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            clipboardManager.clearHistory()
        }
    }
    
    @objc private func showPreferences() {
        NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    /**
     * Shows an alert requesting accessibility permissions
     */
    private func showAccessibilityAlert() {
        let alert = NSAlert()
        alert.messageText = "Accessibility Permission Required"
        alert.informativeText = "Clipboard History needs accessibility permission to register global keyboard shortcuts. Please grant permission in System Preferences > Security & Privacy > Privacy > Accessibility."
        alert.addButton(withTitle: "Open System Preferences")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .informational
        
        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            keyboardManager.requestAccessibilityPermissions()
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
        }
    }
    
    /**
     * Simulates a paste command to the frontmost application
     */
    private func simulatePaste() {
        // Create a paste event
        let source = CGEventSource(stateID: .hidSystemState)
        
        // Command+V key down
        let keyDownEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) // V key
        keyDownEvent?.flags = .maskCommand
        
        // Command+V key up
        let keyUpEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false) // V key
        keyUpEvent?.flags = .maskCommand
        
        // Post events
        keyDownEvent?.post(tap: .cghidEventTap)
        keyUpEvent?.post(tap: .cghidEventTap)
    }
}

// MARK: - NSMenuDelegate

extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        updateRecentItemsMenu(menu)
    }
}
