import Foundation
import AppKit
import Combine

/**
 * ClipboardManager monitors the system clipboard and manages clipboard history.
 * Provides real-time clipboard monitoring with configurable history limits and exclusions.
 *
 * @author GitHub Copilot
 */
class ClipboardManager: ObservableObject {
    @Published var clipboardItems: [ClipboardItem] = []
    @Published var isMonitoring: Bool = false
    
    private var timer: Timer?
    private var lastChangeCount: Int = 0
    private let pasteboard = NSPasteboard.general
    private let storageManager = StorageManager.shared
    
    // Configuration
    private let maxHistorySize: Int = 100
    private let pollInterval: TimeInterval = 0.5
    private let excludedApps: Set<String> = ["Keychain Access", "1Password", "Bitwarden"]
    
    static let shared = ClipboardManager()
    
    private init() {
        loadStoredHistory()
        setupClipboardMonitoring()
    }
    
    /**
     * Starts monitoring the clipboard for changes
     */
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        isMonitoring = true
        lastChangeCount = pasteboard.changeCount
        
        timer = Timer.scheduledTimer(withTimeInterval: pollInterval, repeats: true) { [weak self] _ in
            self?.checkClipboardChanges()
        }
        
        print("📋 Clipboard monitoring started")
    }
    
    /**
     * Stops monitoring the clipboard
     */
    func stopMonitoring() {
        guard isMonitoring else { return }
        
        isMonitoring = false
        timer?.invalidate()
        timer = nil
        
        print("📋 Clipboard monitoring stopped")
    }
    
    /**
     * Checks for clipboard changes and processes new content
     */
    private func checkClipboardChanges() {
        let currentChangeCount = pasteboard.changeCount
        
        guard currentChangeCount != lastChangeCount else { return }
        
        lastChangeCount = currentChangeCount
        processClipboardContent()
    }
    
    /**
     * Processes the current clipboard content and adds it to history
     */
    private func processClipboardContent() {
        guard let content = getClipboardContent() else { return }
        
        // Skip if content is empty or too large
        guard !content.isEmpty && content.count <= 10_000_000 else { return }
        
        // Skip if from excluded app
        if let sourceApp = getCurrentAppName(), excludedApps.contains(sourceApp) {
            print("📋 Skipping content from excluded app: \(sourceApp)")
            return
        }
        
        // Check if this content already exists in recent history
        if let existingIndex = clipboardItems.firstIndex(where: { $0.content == content }) {
            // Move existing item to front
            let existingItem = clipboardItems.remove(at: existingIndex)
            var updatedItem = existingItem
            clipboardItems.insert(updatedItem, at: 0)
            saveHistory()
            return
        }
        
        // Create new clipboard item
        let sourceApp = getCurrentAppName()
        let newItem = ClipboardItem(content: content, sourceApp: sourceApp)
        
        DispatchQueue.main.async { [weak self] in
            self?.addClipboardItem(newItem)
        }
    }
    
    /**
     * Retrieves content from the clipboard
     * @return The clipboard content as a string, or nil if unavailable
     */
    private func getClipboardContent() -> String? {
        // Try to get string content first
        if let string = pasteboard.string(forType: .string) {
            return string
        }
        
        // Try to get file URLs
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] {
            let paths = urls.map { $0.path }.joined(separator: "\n")
            if !paths.isEmpty {
                return paths
            }
        }
        
        // Try to get image data (convert to placeholder text)
        if let imageData = pasteboard.data(forType: .png) ?? pasteboard.data(forType: .jpeg) ?? pasteboard.data(forType: .tiff) {
            let sizeInKB = imageData.count / 1024
            return "[Image: \(sizeInKB) KB]"
        }
        
        return nil
    }
    
    /**
     * Gets the name of the currently active application
     * @return The application name or nil if unavailable
     */
    private func getCurrentAppName() -> String? {
        guard let frontmostApp = NSWorkspace.shared.frontmostApplication else { return nil }
        return frontmostApp.localizedName
    }
    
    /**
     * Adds a new clipboard item to the history
     * @param item The ClipboardItem to add
     */
    private func addClipboardItem(_ item: ClipboardItem) {
        clipboardItems.insert(item, at: 0)
        
        // Remove excess items while preserving pinned items
        while clipboardItems.count > maxHistorySize {
            if let lastItem = clipboardItems.last, !lastItem.isPinned {
                clipboardItems.removeLast()
            } else {
                break
            }
        }
        
        saveHistory()
        print("📋 Added clipboard item: \(item.preview)")
    }
    
    /**
     * Copies a clipboard item back to the system clipboard
     * @param item The ClipboardItem to copy
     */
    func copyToClipboard(_ item: ClipboardItem) {
        pasteboard.clearContents()
        pasteboard.setString(item.content, forType: .string)
        lastChangeCount = pasteboard.changeCount
        
        // Move item to front of history
        if let index = clipboardItems.firstIndex(of: item) {
            let movedItem = clipboardItems.remove(at: index)
            clipboardItems.insert(movedItem, at: 0)
            saveHistory()
        }
        
        print("📋 Copied to clipboard: \(item.preview)")
    }
    
    /**
     * Toggles the pinned status of a clipboard item
     * @param item The ClipboardItem to toggle
     */
    func togglePin(for item: ClipboardItem) {
        guard let index = clipboardItems.firstIndex(of: item) else { return }
        
        clipboardItems[index] = clipboardItems[index].withPinnedStatus(!item.isPinned)
        saveHistory()
        
        let status = clipboardItems[index].isPinned ? "pinned" : "unpinned"
        print("📋 Item \(status): \(item.preview)")
    }
    
    /**
     * Removes a specific clipboard item from history
     * @param item The ClipboardItem to remove
     */
    func removeItem(_ item: ClipboardItem) {
        clipboardItems.removeAll { $0.id == item.id }
        saveHistory()
        print("📋 Removed item: \(item.preview)")
    }
    
    /**
     * Clears all clipboard history except pinned items
     */
    func clearHistory() {
        clipboardItems.removeAll { !$0.isPinned }
        saveHistory()
        print("📋 Cleared clipboard history (kept pinned items)")
    }
    
    /**
     * Clears all clipboard history including pinned items
     */
    func clearAllHistory() {
        clipboardItems.removeAll()
        saveHistory()
        print("📋 Cleared all clipboard history")
    }
    
    /**
     * Filters clipboard items based on search query
     * @param query The search string
     * @return Filtered array of ClipboardItems
     */
    func filteredItems(searchQuery: String) -> [ClipboardItem] {
        guard !searchQuery.isEmpty else { return clipboardItems }
        
        return clipboardItems.filter { item in
            item.matches(searchQuery: searchQuery)
        }
    }
    
    // MARK: - Persistence
    
    /**
     * Saves the current clipboard history to storage
     */
    private func saveHistory() {
        storageManager.saveClipboardItems(clipboardItems)
    }
    
    /**
     * Loads clipboard history from storage
     */
    private func loadStoredHistory() {
        clipboardItems = storageManager.loadClipboardItems()
        print("📋 Loaded \(clipboardItems.count) items from storage")
    }
    
    /**
     * Sets up clipboard monitoring when the app starts
     */
    private func setupClipboardMonitoring() {
        // Start monitoring when app becomes active
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.startMonitoring()
        }
        
        // Stop monitoring when app becomes inactive (optional for battery saving)
        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // Optionally stop monitoring when inactive
            // self?.stopMonitoring()
        }
    }
    
    deinit {
        stopMonitoring()
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - Configuration Extension

extension ClipboardManager {
    /**
     * Updates the maximum history size
     * @param newSize The new maximum number of items to keep
     */
    func updateMaxHistorySize(_ newSize: Int) {
        // This would be connected to user preferences
        // For now, it's a placeholder for future enhancement
    }
    
    /**
     * Updates the list of excluded applications
     * @param apps Set of application names to exclude
     */
    func updateExcludedApps(_ apps: Set<String>) {
        // This would be connected to user preferences
        // For now, it's a placeholder for future enhancement
    }
}
