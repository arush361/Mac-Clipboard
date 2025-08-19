import Foundation
import Combine

/**
 * StorageManager handles persistent storage of clipboard history using UserDefaults and FileManager.
 * Provides secure local storage with automatic cleanup and data validation.
 *
 * @author GitHub Copilot
 */
class StorageManager: ObservableObject {
    static let shared = StorageManager()
    
    private let userDefaults = UserDefaults.standard
    private let fileManager = FileManager.default
    
    // Storage keys
    private let clipboardItemsKey = "ClipboardHistoryItems"
    private let preferencesKey = "ClipboardHistoryPreferences"
    private let lastCleanupKey = "LastCleanupDate"
    
    // File paths
    private lazy var documentsDirectory: URL = {
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    }()
    
    private lazy var appDataDirectory: URL = {
        let appDir = documentsDirectory.appendingPathComponent("ClipboardHistory", isDirectory: true)
        createDirectoryIfNeeded(appDir)
        return appDir
    }()
    
    private lazy var clipboardDataFile: URL = {
        return appDataDirectory.appendingPathComponent("clipboard_items.json")
    }()
    
    private init() {
        setupStorage()
        schedulePeriodicCleanup()
    }
    
    // MARK: - Clipboard Items Storage
    
    /**
     * Saves clipboard items to persistent storage
     * @param items Array of ClipboardItems to save
     */
    func saveClipboardItems(_ items: [ClipboardItem]) {
        do {
            let data = try JSONEncoder().encode(items)
            try data.write(to: clipboardDataFile)
            
            // Also save to UserDefaults as backup (limited to recent items)
            let recentItems = Array(items.prefix(20))
            let recentData = try JSONEncoder().encode(recentItems)
            userDefaults.set(recentData, forKey: clipboardItemsKey)
            
            print("💾 Saved \(items.count) clipboard items to storage")
        } catch {
            print("❌ Failed to save clipboard items: \(error.localizedDescription)")
        }
    }
    
    /**
     * Loads clipboard items from persistent storage
     * @return Array of ClipboardItems
     */
    func loadClipboardItems() -> [ClipboardItem] {
        // Try to load from file first
        if let items = loadFromFile() {
            return items
        }
        
        // Fallback to UserDefaults
        if let items = loadFromUserDefaults() {
            // Migrate to file storage
            saveClipboardItems(items)
            return items
        }
        
        return []
    }
    
    /**
     * Loads clipboard items from JSON file
     * @return Array of ClipboardItems or nil if failed
     */
    private func loadFromFile() -> [ClipboardItem]? {
        guard fileManager.fileExists(atPath: clipboardDataFile.path) else {
            return nil
        }
        
        do {
            let data = try Data(contentsOf: clipboardDataFile)
            let items = try JSONDecoder().decode([ClipboardItem].self, from: data)
            return items
        } catch {
            print("❌ Failed to load from file: \(error.localizedDescription)")
            return nil
        }
    }
    
    /**
     * Loads clipboard items from UserDefaults (legacy/backup)
     * @return Array of ClipboardItems or nil if failed
     */
    private func loadFromUserDefaults() -> [ClipboardItem]? {
        guard let data = userDefaults.data(forKey: clipboardItemsKey) else {
            return nil
        }
        
        do {
            let items = try JSONDecoder().decode([ClipboardItem].self, from: data)
            return items
        } catch {
            print("❌ Failed to load from UserDefaults: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Preferences Storage
    
    /**
     * Saves user preferences
     * @param preferences Dictionary of preference values
     */
    func savePreferences(_ preferences: [String: Any]) {
        userDefaults.set(preferences, forKey: preferencesKey)
        print("💾 Saved preferences to storage")
    }
    
    /**
     * Loads user preferences
     * @return Dictionary of preference values
     */
    func loadPreferences() -> [String: Any] {
        return userDefaults.dictionary(forKey: preferencesKey) ?? [:]
    }
    
    /**
     * Saves a specific preference value
     * @param value The value to save
     * @param key The preference key
     */
    func setPreference<T>(_ value: T, forKey key: String) {
        var preferences = loadPreferences()
        preferences[key] = value
        savePreferences(preferences)
    }
    
    /**
     * Retrieves a specific preference value
     * @param key The preference key
     * @param defaultValue The default value if key doesn't exist
     * @return The preference value or default
     */
    func getPreference<T>(_ key: String, defaultValue: T) -> T {
        let preferences = loadPreferences()
        return preferences[key] as? T ?? defaultValue
    }
    
    // MARK: - Data Management
    
    /**
     * Clears all stored clipboard data
     */
    func clearAllData() {
        do {
            // Remove file storage
            if fileManager.fileExists(atPath: clipboardDataFile.path) {
                try fileManager.removeItem(at: clipboardDataFile)
            }
            
            // Clear UserDefaults
            userDefaults.removeObject(forKey: clipboardItemsKey)
            
            print("💾 Cleared all clipboard data")
        } catch {
            print("❌ Failed to clear data: \(error.localizedDescription)")
        }
    }
    
    /**
     * Performs cleanup of old data and optimizes storage
     */
    func performCleanup() {
        let now = Date()
        
        // Load current items
        var items = loadClipboardItems()
        let originalCount = items.count
        
        // Remove items older than 30 days (except pinned)
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: now) ?? now
        items = items.filter { item in
            item.isPinned || item.timestamp > thirtyDaysAgo
        }
        
        // Limit total items (except pinned)
        let pinnedItems = items.filter { $0.isPinned }
        let unpinnedItems = items.filter { !$0.isPinned }
        let maxUnpinnedItems = 100
        
        if unpinnedItems.count > maxUnpinnedItems {
            let recentUnpinned = Array(unpinnedItems.prefix(maxUnpinnedItems))
            items = pinnedItems + recentUnpinned
        }
        
        // Save cleaned data
        if items.count != originalCount {
            saveClipboardItems(items)
            print("💾 Cleanup: Removed \(originalCount - items.count) old items")
        }
        
        // Update last cleanup date
        userDefaults.set(now, forKey: lastCleanupKey)
        
        // Clean up temporary files
        cleanupTempFiles()
    }
    
    /**
     * Cleans up temporary files in the app data directory
     */
    private func cleanupTempFiles() {
        do {
            let contents = try fileManager.contentsOfDirectory(at: appDataDirectory, includingPropertiesForKeys: nil)
            
            for url in contents {
                // Remove any .tmp files or other temporary files
                if url.pathExtension == "tmp" || url.lastPathComponent.hasPrefix("temp_") {
                    try fileManager.removeItem(at: url)
                }
            }
        } catch {
            print("❌ Failed to cleanup temp files: \(error.localizedDescription)")
        }
    }
    
    /**
     * Gets storage usage statistics
     * @return Dictionary with storage information
     */
    func getStorageInfo() -> [String: Any] {
        var info: [String: Any] = [:]
        
        // File size
        if let attributes = try? fileManager.attributesOfItem(atPath: clipboardDataFile.path) {
            let fileSize = attributes[.size] as? Int64 ?? 0
            info["fileSize"] = fileSize
            info["fileSizeFormatted"] = ByteCountFormatter().string(fromByteCount: fileSize)
        }
        
        // Item count
        let items = loadClipboardItems()
        info["itemCount"] = items.count
        info["pinnedCount"] = items.filter { $0.isPinned }.count
        
        // Last cleanup
        if let lastCleanup = userDefaults.object(forKey: lastCleanupKey) as? Date {
            info["lastCleanup"] = lastCleanup
        }
        
        return info
    }
    
    // MARK: - Setup and Utilities
    
    /**
     * Sets up storage directories and performs initial configuration
     */
    private func setupStorage() {
        createDirectoryIfNeeded(appDataDirectory)
        
        // Perform cleanup if it's been more than 7 days
        let lastCleanup = userDefaults.object(forKey: lastCleanupKey) as? Date
        let sevenDaysAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        
        if lastCleanup == nil || lastCleanup! < sevenDaysAgo {
            DispatchQueue.global(qos: .utility).async { [weak self] in
                self?.performCleanup()
            }
        }
    }
    
    /**
     * Creates a directory if it doesn't exist
     * @param url The directory URL to create
     */
    private func createDirectoryIfNeeded(_ url: URL) {
        if !fileManager.fileExists(atPath: url.path) {
            do {
                try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
            } catch {
                print("❌ Failed to create directory: \(error.localizedDescription)")
            }
        }
    }
    
    /**
     * Schedules periodic cleanup operations
     */
    private func schedulePeriodicCleanup() {
        // Schedule cleanup every 24 hours
        Timer.scheduledTimer(withTimeInterval: 24 * 60 * 60, repeats: true) { [weak self] _ in
            DispatchQueue.global(qos: .utility).async {
                self?.performCleanup()
            }
        }
    }
}

// MARK: - Export/Import Functionality

extension StorageManager {
    /**
     * Exports clipboard history to a file
     * @param url The destination URL
     * @throws Error if export fails
     */
    func exportHistory(to url: URL) throws {
        let items = loadClipboardItems()
        let exportData = [
            "exportDate": Date(),
            "version": "1.0",
            "items": items
        ] as [String: Any]
        
        let jsonData = try JSONSerialization.data(withJSONObject: exportData, options: .prettyPrinted)
        try jsonData.write(to: url)
        
        print("💾 Exported \(items.count) items to \(url.lastPathComponent)")
    }
    
    /**
     * Imports clipboard history from a file
     * @param url The source URL
     * @throws Error if import fails
     */
    func importHistory(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let importData = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        
        guard let itemsData = importData?["items"],
              let jsonData = try? JSONSerialization.data(withJSONObject: itemsData),
              let items = try? JSONDecoder().decode([ClipboardItem].self, from: jsonData) else {
            throw NSError(domain: "ImportError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid import file format"])
        }
        
        // Merge with existing items
        var existingItems = loadClipboardItems()
        let newItems = items.filter { newItem in
            !existingItems.contains { $0.content == newItem.content }
        }
        
        existingItems.append(contentsOf: newItems)
        saveClipboardItems(existingItems)
        
        print("💾 Imported \(newItems.count) new items from \(url.lastPathComponent)")
    }
}
