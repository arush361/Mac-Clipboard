import SwiftUI
import AppKit

/**
 * PreferencesView provides a comprehensive settings interface for the clipboard manager.
 * Includes configuration for shortcuts, history limits, exclusions, and privacy settings.
 *
 * @author GitHub Copilot
 */
struct PreferencesView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @EnvironmentObject var keyboardManager: KeyboardShortcutManager
    @State private var selectedTab: PreferencesTab = .general
    
    enum PreferencesTab: String, CaseIterable {
        case general = "General"
        case shortcuts = "Shortcuts"
        case privacy = "Privacy"
        case advanced = "Advanced"
        
        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .shortcuts: return "keyboard"
            case .privacy: return "lock.shield"
            case .advanced: return "slider.horizontal.3"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            // Sidebar
            List(PreferencesTab.allCases, id: \.self, selection: $selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(SidebarListStyle())
            .frame(minWidth: 150, maxWidth: 200)
            
            // Main content
            Group {
                switch selectedTab {
                case .general:
                    GeneralPreferencesView()
                case .shortcuts:
                    ShortcutsPreferencesView()
                case .privacy:
                    PrivacyPreferencesView()
                case .advanced:
                    AdvancedPreferencesView()
                }
            }
            .frame(minWidth: 400, maxWidth: .infinity)
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(selectedTab.rawValue)
                        .font(.headline)
                }
            }
        }
        .frame(width: 600, height: 500)
        .environmentObject(clipboardManager)
        .environmentObject(keyboardManager)
    }
}

// MARK: - General Preferences

struct GeneralPreferencesView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @AppStorage("maxHistorySize") private var maxHistorySize = 100
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInDock") private var showInDock = false
    @AppStorage("enableSounds") private var enableSounds = true
    @AppStorage("enableNotifications") private var enableNotifications = false
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    // History size
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Maximum history size:")
                            Spacer()
                            Text("\(maxHistorySize) items")
                                .foregroundColor(.secondary)
                        }
                        
                        Slider(value: Binding(
                            get: { Double(maxHistorySize) },
                            set: { maxHistorySize = Int($0) }
                        ), in: 25...500, step: 25)
                        
                        HStack {
                            Text("25")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("500")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    // Launch options
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Launch at login", isOn: $launchAtLogin)
                            .onChange(of: launchAtLogin) { newValue in
                                toggleLaunchAtLogin(newValue)
                            }
                        
                        Toggle("Show in Dock", isOn: $showInDock)
                            .onChange(of: showInDock) { newValue in
                                updateDockVisibility(newValue)
                            }
                        
                        Toggle("Enable sound effects", isOn: $enableSounds)
                        
                        Toggle("Show notifications", isOn: $enableNotifications)
                    }
                    
                    Divider()
                    
                    // Status information
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Status Information")
                            .font(.headline)
                        
                        StatusRow(label: "Clipboard monitoring", 
                                 value: clipboardManager.isMonitoring ? "Active" : "Inactive",
                                 color: clipboardManager.isMonitoring ? .green : .red)
                        
                        StatusRow(label: "Items in history", 
                                 value: "\(clipboardManager.clipboardItems.count)")
                        
                        StatusRow(label: "Pinned items", 
                                 value: "\(clipboardManager.clipboardItems.filter { $0.isPinned }.count)")
                        
                        StatusRow(label: "Keyboard shortcut", 
                                 value: keyboardManager.currentShortcut)
                    }
                }
            }
            
            Section {
                HStack {
                    Button("Clear All History") {
                        showClearHistoryAlert()
                    }
                    .foregroundColor(.red)
                    
                    Spacer()
                    
                    Button("Export History...") {
                        exportHistory()
                    }
                    
                    Button("Import History...") {
                        importHistory()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .padding()
    }
    
    private func toggleLaunchAtLogin(_ enabled: Bool) {
        // Implementation for launch at login
        // This would typically use SMLoginItemSetEnabled or similar API
        print("Launch at login: \(enabled)")
    }
    
    private func updateDockVisibility(_ showInDock: Bool) {
        DispatchQueue.main.async {
            NSApp.setActivationPolicy(showInDock ? .regular : .accessory)
        }
    }
    
    private func showClearHistoryAlert() {
        let alert = NSAlert()
        alert.messageText = "Clear All Clipboard History"
        alert.informativeText = "This will permanently delete all clipboard items including pinned ones. This action cannot be undone."
        alert.addButton(withTitle: "Clear All")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .critical
        
        if alert.runModal() == .alertFirstButtonReturn {
            clipboardManager.clearAllHistory()
        }
    }
    
    private func exportHistory() {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.json]
        savePanel.nameFieldStringValue = "clipboard-history-\(Date().formatted(date: .numeric, time: .omitted)).json"
        
        if savePanel.runModal() == .OK, let url = savePanel.url {
            do {
                try StorageManager.shared.exportHistory(to: url)
                showSuccessAlert(message: "History exported successfully")
            } catch {
                showErrorAlert(message: "Failed to export history: \(error.localizedDescription)")
            }
        }
    }
    
    private func importHistory() {
        let openPanel = NSOpenPanel()
        openPanel.allowedContentTypes = [.json]
        openPanel.allowsMultipleSelection = false
        
        if openPanel.runModal() == .OK, let url = openPanel.url {
            do {
                try StorageManager.shared.importHistory(from: url)
                showSuccessAlert(message: "History imported successfully")
            } catch {
                showErrorAlert(message: "Failed to import history: \(error.localizedDescription)")
            }
        }
    }
    
    private func showSuccessAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "Success"
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.runModal()
    }
    
    private func showErrorAlert(message: String) {
        let alert = NSAlert()
        alert.messageText = "Error"
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.runModal()
    }
}

// MARK: - Shortcuts Preferences

struct ShortcutsPreferencesView: View {
    @EnvironmentObject var keyboardManager: KeyboardShortcutManager
    @State private var selectedPreset: ShortcutPreset = .commandShiftV
    @State private var isRecording = false
    @State private var recordedKeys = ""
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Global Keyboard Shortcut")
                        .font(.headline)
                    
                    Text("Choose a keyboard shortcut to open the clipboard history overlay.")
                        .foregroundColor(.secondary)
                    
                    // Current shortcut display
                    HStack {
                        Text("Current shortcut:")
                        Spacer()
                        Text(keyboardManager.currentShortcut)
                            .font(.system(.body, design: .monospaced))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.secondary.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    
                    Divider()
                    
                    // Preset shortcuts
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Preset Shortcuts")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        ForEach(ShortcutPreset.allCases, id: \.self) { preset in
                            HStack {
                                Button(preset.displayName) {
                                    selectedPreset = preset
                                    applyPreset(preset)
                                }
                                .foregroundColor(selectedPreset == preset ? .accentColor : .primary)
                                
                                Spacer()
                                
                                if selectedPreset == preset {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                }
                            }
                        }
                    }
                    
                    Divider()
                    
                    // Custom shortcut recorder
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Custom Shortcut")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        HStack {
                            Button(isRecording ? "Recording... Press keys" : "Record Custom Shortcut") {
                                toggleRecording()
                            }
                            .disabled(isRecording)
                            
                            if isRecording {
                                Button("Cancel") {
                                    cancelRecording()
                                }
                                .foregroundColor(.red)
                            }
                        }
                        
                        if !recordedKeys.isEmpty {
                            Text("Recorded: \(recordedKeys)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    // Accessibility check
                    AccessibilityCheckView()
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .padding()
    }
    
    private func applyPreset(_ preset: ShortcutPreset) {
        if keyboardManager.applyPreset(preset) {
            print("Applied preset: \(preset.displayName)")
        } else {
            showShortcutError()
        }
    }
    
    private func toggleRecording() {
        isRecording.toggle()
        if isRecording {
            startKeyRecording()
        }
    }
    
    private func cancelRecording() {
        isRecording = false
        recordedKeys = ""
    }
    
    private func startKeyRecording() {
        // Implementation for custom key recording
        // This would monitor key events and build a custom shortcut
        print("Starting key recording...")
    }
    
    private func showShortcutError() {
        let alert = NSAlert()
        alert.messageText = "Shortcut Registration Failed"
        alert.informativeText = "The selected keyboard shortcut could not be registered. It may already be in use by another application."
        alert.alertStyle = .warning
        alert.runModal()
    }
}

// MARK: - Privacy Preferences

struct PrivacyPreferencesView: View {
    @AppStorage("excludeSensitiveApps") private var excludeSensitiveApps = true
    @AppStorage("clearOnLogout") private var clearOnLogout = true
    @AppStorage("enableEncryption") private var enableEncryption = false
    @State private var excludedApps: [String] = ["Keychain Access", "1Password", "Bitwarden"]
    @State private var newAppName = ""
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Privacy & Security")
                        .font(.headline)
                    
                    // Basic privacy settings
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle("Exclude sensitive applications", isOn: $excludeSensitiveApps)
                        
                        Text("When enabled, clipboard content from password managers and other sensitive apps will not be saved.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Toggle("Clear history on logout", isOn: $clearOnLogout)
                        
                        Text("Automatically clear all clipboard history when logging out for enhanced privacy.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Toggle("Encrypt stored data", isOn: $enableEncryption)
                        
                        Text("Encrypt clipboard data using device keychain (experimental feature).")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Divider()
                    
                    // Excluded apps
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Excluded Applications")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("Clipboard content from these applications will not be saved:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        ScrollView {
                            LazyVStack(spacing: 4) {
                                ForEach(excludedApps, id: \.self) { appName in
                                    HStack {
                                        Image(systemName: "app")
                                            .foregroundColor(.secondary)
                                        
                                        Text(appName)
                                        
                                        Spacer()
                                        
                                        Button {
                                            removeExcludedApp(appName)
                                        } label: {
                                            Image(systemName: "minus.circle.fill")
                                                .foregroundColor(.red)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.secondary.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }
                        .frame(maxHeight: 150)
                        
                        HStack {
                            TextField("Application name", text: $newAppName)
                                .textFieldStyle(.roundedBorder)
                            
                            Button("Add") {
                                addExcludedApp()
                            }
                            .disabled(newAppName.isEmpty)
                        }
                    }
                    
                    Divider()
                    
                    // Data management
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Data Management")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        StorageInfoView()
                        
                        HStack {
                            Button("Clear All Data") {
                                clearAllData()
                            }
                            .foregroundColor(.red)
                            
                            Spacer()
                            
                            Button("Optimize Storage") {
                                optimizeStorage()
                            }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .padding()
    }
    
    private func addExcludedApp() {
        guard !newAppName.isEmpty && !excludedApps.contains(newAppName) else { return }
        excludedApps.append(newAppName)
        newAppName = ""
        saveExcludedApps()
    }
    
    private func removeExcludedApp(_ appName: String) {
        excludedApps.removeAll { $0 == appName }
        saveExcludedApps()
    }
    
    private func saveExcludedApps() {
        // Save to user defaults or update clipboard manager
        print("Excluded apps updated: \(excludedApps)")
    }
    
    private func clearAllData() {
        let alert = NSAlert()
        alert.messageText = "Clear All Data"
        alert.informativeText = "This will permanently delete all clipboard history and settings. This action cannot be undone."
        alert.addButton(withTitle: "Clear All")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .critical
        
        if alert.runModal() == .alertFirstButtonReturn {
            StorageManager.shared.clearAllData()
        }
    }
    
    private func optimizeStorage() {
        StorageManager.shared.performCleanup()
        showOptimizationComplete()
    }
    
    private func showOptimizationComplete() {
        let alert = NSAlert()
        alert.messageText = "Storage Optimized"
        alert.informativeText = "Old clipboard items have been cleaned up and storage has been optimized."
        alert.alertStyle = .informational
        alert.runModal()
    }
}

// MARK: - Advanced Preferences

struct AdvancedPreferencesView: View {
    @AppStorage("enableLogging") private var enableLogging = false
    @AppStorage("syncWithiCloud") private var syncWithiCloud = false
    @AppStorage("enableBetaFeatures") private var enableBetaFeatures = false
    @AppStorage("pollInterval") private var pollInterval = 0.5
    
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Advanced Settings")
                        .font(.headline)
                    
                    // Performance settings
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Performance")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Clipboard polling interval:")
                                Spacer()
                                Text("\(pollInterval, specifier: "%.1f")s")
                                    .foregroundColor(.secondary)
                            }
                            
                            Slider(value: $pollInterval, in: 0.1...2.0, step: 0.1)
                            
                            Text("Lower values provide faster response but use more CPU.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    // Experimental features
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Experimental Features")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Toggle("iCloud sync (experimental)", isOn: $syncWithiCloud)
                        
                        Text("Sync clipboard history across your devices using iCloud.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Toggle("Enable beta features", isOn: $enableBetaFeatures)
                        
                        Text("Access experimental features that may be unstable.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Divider()
                    
                    // Debugging
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Debugging")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Toggle("Enable debug logging", isOn: $enableLogging)
                        
                        Text("Creates detailed logs for troubleshooting issues.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            Button("Open Log Files") {
                                openLogFiles()
                            }
                            
                            Button("Reset to Defaults") {
                                resetToDefaults()
                            }
                            .foregroundColor(.red)
                        }
                    }
                    
                    Divider()
                    
                    // App information
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Application Information")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        StatusRow(label: "Version", value: "1.0.0")
                        StatusRow(label: "Build", value: "1")
                        StatusRow(label: "macOS", value: ProcessInfo.processInfo.operatingSystemVersionString)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .padding()
    }
    
    private func openLogFiles() {
        // Open log directory in Finder
        let logsURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/ClipboardHistory")
        NSWorkspace.shared.open(logsURL)
    }
    
    private func resetToDefaults() {
        let alert = NSAlert()
        alert.messageText = "Reset to Defaults"
        alert.informativeText = "This will reset all settings to their default values. Your clipboard history will not be affected."
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        
        if alert.runModal() == .alertFirstButtonReturn {
            resetPreferences()
        }
    }
    
    private func resetPreferences() {
        enableLogging = false
        syncWithiCloud = false
        enableBetaFeatures = false
        pollInterval = 0.5
    }
}

// MARK: - Supporting Views

struct StatusRow: View {
    let label: String
    let value: String
    let color: Color?
    
    init(label: String, value: String, color: Color? = nil) {
        self.label = label
        self.value = value
        self.color = color
    }
    
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundColor(color ?? .secondary)
        }
        .font(.caption)
    }
}

struct AccessibilityCheckView: View {
    @EnvironmentObject var keyboardManager: KeyboardShortcutManager
    @State private var hasPermission = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: hasPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(hasPermission ? .green : .orange)
                
                Text("Accessibility Permission")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Spacer()
                
                if !hasPermission {
                    Button("Grant Permission") {
                        keyboardManager.requestAccessibilityPermissions()
                    }
                }
            }
            
            Text(hasPermission ? 
                 "Global keyboard shortcuts are enabled." : 
                 "Required for global keyboard shortcuts to work.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .onAppear {
            checkPermission()
        }
    }
    
    private func checkPermission() {
        hasPermission = keyboardManager.checkAccessibilityPermissions()
    }
}

struct StorageInfoView: View {
    @State private var storageInfo: [String: Any] = [:]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let fileSize = storageInfo["fileSizeFormatted"] as? String {
                StatusRow(label: "Storage used", value: fileSize)
            }
            
            if let itemCount = storageInfo["itemCount"] as? Int {
                StatusRow(label: "Total items", value: "\(itemCount)")
            }
            
            if let pinnedCount = storageInfo["pinnedCount"] as? Int {
                StatusRow(label: "Pinned items", value: "\(pinnedCount)")
            }
            
            if let lastCleanup = storageInfo["lastCleanup"] as? Date {
                StatusRow(label: "Last cleanup", value: lastCleanup.formatted(date: .abbreviated, time: .omitted))
            }
        }
        .onAppear {
            loadStorageInfo()
        }
    }
    
    private func loadStorageInfo() {
        storageInfo = StorageManager.shared.getStorageInfo()
    }
}

#if DEBUG
struct PreferencesView_Previews: PreviewProvider {
    static var previews: some View {
        PreferencesView()
            .environmentObject(ClipboardManager.shared)
            .environmentObject(KeyboardShortcutManager.shared)
    }
}
#endif
