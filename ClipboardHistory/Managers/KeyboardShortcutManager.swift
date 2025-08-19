import Foundation
import Carbon
import AppKit
import Combine

/**
 * KeyboardShortcutManager handles global keyboard shortcuts for the clipboard history overlay.
 * Provides system-wide hotkey monitoring with customizable key combinations.
 *
 * @author GitHub Copilot
 */
class KeyboardShortcutManager: ObservableObject {
    @Published var isShortcutRegistered: Bool = false
    @Published var currentShortcut: String = "⌘⇧V"
    
    private var eventHotKey: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    
    // Default shortcut: Command + Shift + V
    private var keyCode: UInt32 = UInt32(kVK_ANSI_V)
    private var modifiers: UInt32 = UInt32(cmdKey | shiftKey)
    
    static let shared = KeyboardShortcutManager()
    
    // Callback for when shortcut is triggered
    var onShortcutTriggered: (() -> Void)?
    
    private init() {
        setupEventHandler()
    }
    
    /**
     * Registers the global keyboard shortcut
     * @return true if registration was successful
     */
    func registerShortcut() -> Bool {
        guard !isShortcutRegistered else { return true }
        
        // Unregister any existing shortcut first
        unregisterShortcut()
        
        let hotKeyID = EventHotKeyID(signature: UTGetOSTypeFromString("CBHS" as CFString), id: 1)
        
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &eventHotKey
        )
        
        if status == noErr {
            isShortcutRegistered = true
            print("⌨️ Registered keyboard shortcut: \(currentShortcut)")
            return true
        } else {
            print("❌ Failed to register keyboard shortcut. Status: \(status)")
            return false
        }
    }
    
    /**
     * Unregisters the global keyboard shortcut
     */
    func unregisterShortcut() {
        if let hotKey = eventHotKey {
            UnregisterEventHotKey(hotKey)
            eventHotKey = nil
            isShortcutRegistered = false
            print("⌨️ Unregistered keyboard shortcut")
        }
    }
    
    /**
     * Updates the keyboard shortcut to a new key combination
     * @param keyCode The virtual key code
     * @param modifierFlags The modifier key flags
     * @return true if the update was successful
     */
    func updateShortcut(keyCode: UInt32, modifierFlags: NSEvent.ModifierFlags) -> Bool {
        // Convert NSEvent.ModifierFlags to Carbon modifiers
        var carbonModifiers: UInt32 = 0
        
        if modifierFlags.contains(.command) {
            carbonModifiers |= UInt32(cmdKey)
        }
        if modifierFlags.contains(.option) {
            carbonModifiers |= UInt32(optionKey)
        }
        if modifierFlags.contains(.control) {
            carbonModifiers |= UInt32(controlKey)
        }
        if modifierFlags.contains(.shift) {
            carbonModifiers |= UInt32(shiftKey)
        }
        
        // Validate the key combination
        guard carbonModifiers != 0 else {
            print("❌ Invalid shortcut: at least one modifier key is required")
            return false
        }
        
        // Unregister current shortcut
        unregisterShortcut()
        
        // Update to new shortcut
        self.keyCode = keyCode
        self.modifiers = carbonModifiers
        self.currentShortcut = formatShortcutString(keyCode: keyCode, modifiers: modifierFlags)
        
        // Re-register with new combination
        return registerShortcut()
    }
    
    /**
     * Sets up the Carbon event handler for processing hotkey events
     */
    private func setupEventHandler() {
        let eventTypes = [EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: OSType(kEventHotKeyPressed))]
        
        let status = InstallEventHandler(
            GetEventDispatcherTarget(),
            { (nextHandler, event, userData) -> OSStatus in
                // Call the instance method through the user data pointer
                let manager = Unmanaged<KeyboardShortcutManager>.fromOpaque(userData!).takeUnretainedValue()
                return manager.handleHotKeyEvent(event: event)
            },
            1,
            eventTypes,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
        
        if status != noErr {
            print("❌ Failed to install event handler. Status: \(status)")
        }
    }
    
    /**
     * Handles the hot key event when triggered
     * @param event The Carbon event
     * @return OSStatus indicating success or failure
     */
    private func handleHotKeyEvent(event: EventRef) -> OSStatus {
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            OSType(kEventParamDirectObject),
            OSType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        
        if status == noErr && hotKeyID.signature == UTGetOSTypeFromString("CBHS" as CFString) {
            DispatchQueue.main.async { [weak self] in
                self?.onShortcutTriggered?()
            }
            return noErr
        }
        
        return eventNotHandledErr
    }
    
    /**
     * Formats a keyboard shortcut into a human-readable string
     * @param keyCode The virtual key code
     * @param modifiers The modifier flags
     * @return Formatted shortcut string
     */
    private func formatShortcutString(keyCode: UInt32, modifiers: NSEvent.ModifierFlags) -> String {
        var shortcutString = ""
        
        if modifiers.contains(.control) {
            shortcutString += "⌃"
        }
        if modifiers.contains(.option) {
            shortcutString += "⌥"
        }
        if modifiers.contains(.shift) {
            shortcutString += "⇧"
        }
        if modifiers.contains(.command) {
            shortcutString += "⌘"
        }
        
        // Add the key character
        shortcutString += keyCodeToString(keyCode)
        
        return shortcutString
    }
    
    /**
     * Converts a virtual key code to its string representation
     * @param keyCode The virtual key code
     * @return String representation of the key
     */
    private func keyCodeToString(_ keyCode: UInt32) -> String {
        switch keyCode {
        case UInt32(kVK_ANSI_A): return "A"
        case UInt32(kVK_ANSI_B): return "B"
        case UInt32(kVK_ANSI_C): return "C"
        case UInt32(kVK_ANSI_D): return "D"
        case UInt32(kVK_ANSI_E): return "E"
        case UInt32(kVK_ANSI_F): return "F"
        case UInt32(kVK_ANSI_G): return "G"
        case UInt32(kVK_ANSI_H): return "H"
        case UInt32(kVK_ANSI_I): return "I"
        case UInt32(kVK_ANSI_J): return "J"
        case UInt32(kVK_ANSI_K): return "K"
        case UInt32(kVK_ANSI_L): return "L"
        case UInt32(kVK_ANSI_M): return "M"
        case UInt32(kVK_ANSI_N): return "N"
        case UInt32(kVK_ANSI_O): return "O"
        case UInt32(kVK_ANSI_P): return "P"
        case UInt32(kVK_ANSI_Q): return "Q"
        case UInt32(kVK_ANSI_R): return "R"
        case UInt32(kVK_ANSI_S): return "S"
        case UInt32(kVK_ANSI_T): return "T"
        case UInt32(kVK_ANSI_U): return "U"
        case UInt32(kVK_ANSI_V): return "V"
        case UInt32(kVK_ANSI_W): return "W"
        case UInt32(kVK_ANSI_X): return "X"
        case UInt32(kVK_ANSI_Y): return "Y"
        case UInt32(kVK_ANSI_Z): return "Z"
        case UInt32(kVK_ANSI_0): return "0"
        case UInt32(kVK_ANSI_1): return "1"
        case UInt32(kVK_ANSI_2): return "2"
        case UInt32(kVK_ANSI_3): return "3"
        case UInt32(kVK_ANSI_4): return "4"
        case UInt32(kVK_ANSI_5): return "5"
        case UInt32(kVK_ANSI_6): return "6"
        case UInt32(kVK_ANSI_7): return "7"
        case UInt32(kVK_ANSI_8): return "8"
        case UInt32(kVK_ANSI_9): return "9"
        case UInt32(kVK_Space): return "Space"
        case UInt32(kVK_Return): return "↩"
        case UInt32(kVK_Tab): return "⇥"
        case UInt32(kVK_Delete): return "⌫"
        case UInt32(kVK_Escape): return "⎋"
        case UInt32(kVK_F1): return "F1"
        case UInt32(kVK_F2): return "F2"
        case UInt32(kVK_F3): return "F3"
        case UInt32(kVK_F4): return "F4"
        case UInt32(kVK_F5): return "F5"
        case UInt32(kVK_F6): return "F6"
        case UInt32(kVK_F7): return "F7"
        case UInt32(kVK_F8): return "F8"
        case UInt32(kVK_F9): return "F9"
        case UInt32(kVK_F10): return "F10"
        case UInt32(kVK_F11): return "F11"
        case UInt32(kVK_F12): return "F12"
        default: return "?"
        }
    }
    
    /**
     * Checks if the current user has accessibility permissions
     * @return true if accessibility permissions are granted
     */
    func checkAccessibilityPermissions() -> Bool {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: false]
        return AXIsProcessTrustedWithOptions(options)
    }
    
    /**
     * Requests accessibility permissions from the user
     */
    func requestAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options)
    }
    
    /**
     * Gets a list of commonly used keyboard shortcuts for validation
     * @return Array of common shortcut strings
     */
    func getCommonShortcuts() -> [String] {
        return [
            "⌘⇧V", // Default
            "⌘⌥V",
            "⌃⇧V",
            "⌘⇧C",
            "⌘⌥C",
            "⌃⌥V"
        ]
    }
    
    deinit {
        unregisterShortcut()
        
        if let handler = eventHandler {
            RemoveEventHandler(handler)
        }
    }
}

// MARK: - Preset Shortcuts

extension KeyboardShortcutManager {
    /**
     * Sets the shortcut to a preset combination
     * @param preset The preset shortcut type
     * @return true if the preset was applied successfully
     */
    func applyPreset(_ preset: ShortcutPreset) -> Bool {
        return updateShortcut(keyCode: preset.keyCode, modifierFlags: preset.modifiers)
    }
}

/**
 * Predefined keyboard shortcut presets
 */
enum ShortcutPreset: CaseIterable {
    case commandShiftV
    case commandOptionV
    case controlShiftV
    case commandShiftC
    
    var displayName: String {
        switch self {
        case .commandShiftV: return "⌘⇧V (Default)"
        case .commandOptionV: return "⌘⌥V"
        case .controlShiftV: return "⌃⇧V"
        case .commandShiftC: return "⌘⇧C"
        }
    }
    
    var keyCode: UInt32 {
        switch self {
        case .commandShiftV, .commandOptionV, .controlShiftV:
            return UInt32(kVK_ANSI_V)
        case .commandShiftC:
            return UInt32(kVK_ANSI_C)
        }
    }
    
    var modifiers: NSEvent.ModifierFlags {
        switch self {
        case .commandShiftV:
            return [.command, .shift]
        case .commandOptionV:
            return [.command, .option]
        case .controlShiftV:
            return [.control, .shift]
        case .commandShiftC:
            return [.command, .shift]
        }
    }
}
