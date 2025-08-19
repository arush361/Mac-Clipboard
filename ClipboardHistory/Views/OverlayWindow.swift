import SwiftUI
import AppKit

/**
 * OverlayWindowController manages the floating overlay window that displays clipboard history.
 * Provides a Spotlight-like interface with search, filtering, and keyboard navigation.
 *
 * @author GitHub Copilot
 */
class OverlayWindowController: NSWindowController {
    private let clipboardManager = ClipboardManager.shared
    private let keyboardManager = KeyboardShortcutManager.shared
    
    convenience init() {
        let window = OverlayWindow()
        self.init(window: window)
        setupWindow()
        setupKeyboardHandling()
    }
    
    /**
     * Configures the overlay window properties and behavior
     */
    private func setupWindow() {
        guard let window = window as? OverlayWindow else { return }
        
        // Window configuration
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isMovableByWindowBackground = false
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.borderless, .nonactivatingPanel]
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        // Center window on screen
        centerWindowOnScreen()
        
        // Set up content view
        let contentView = OverlayContentView()
            .environmentObject(clipboardManager)
            .environmentObject(keyboardManager)
        
        window.contentView = NSHostingView(rootView: contentView)
        
        // Window delegate for handling close events
        window.delegate = self
    }
    
    /**
     * Sets up keyboard event handling for the overlay
     */
    private func setupKeyboardHandling() {
        // Monitor key events for ESC to close
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { // ESC key
                self?.closeWindow()
                return nil
            }
            return event
        }
    }
    
    /**
     * Centers the window on the current screen
     */
    private func centerWindowOnScreen() {
        guard let window = window, let screen = NSScreen.main else { return }
        
        let windowSize = NSSize(width: 600, height: 500)
        let screenFrame = screen.visibleFrame
        
        let x = screenFrame.midX - windowSize.width / 2
        let y = screenFrame.midY - windowSize.height / 2
        
        window.setFrame(NSRect(origin: NSPoint(x: x, y: y), size: windowSize), display: true)
    }
    
    /**
     * Shows the overlay window with animation
     */
    override func showWindow(_ sender: Any?) {
        guard let window = window else { return }
        
        // Reset window position and size
        centerWindowOnScreen()
        
        // Show with fade-in animation
        window.alphaValue = 0.0
        window.makeKeyAndOrderFront(nil)
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().alphaValue = 1.0
        }
        
        // Activate app to ensure proper focus
        NSApp.activate(ignoringOtherApps: true)
    }
    
    /**
     * Closes the overlay window with animation
     */
    func closeWindow() {
        guard let window = window else { return }
        
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.15
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().alphaValue = 0.0
        } completionHandler: {
            window.orderOut(nil)
            window.alphaValue = 1.0
        }
    }
}

// MARK: - NSWindowDelegate

extension OverlayWindowController: NSWindowDelegate {
    func windowDidResignKey(_ notification: Notification) {
        // Close when window loses focus
        closeWindow()
    }
}

/**
 * Custom NSWindow subclass for the overlay
 */
class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupAppearance()
    }
    
    private func setupAppearance() {
        // Enable vibrancy effect
        let visualEffect = NSVisualEffectView()
        visualEffect.material = .hudWindow
        visualEffect.blendingMode = .behindWindow
        visualEffect.state = .active
        
        contentView = visualEffect
    }
}

/**
 * Main content view for the overlay window
 */
struct OverlayContentView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @EnvironmentObject var keyboardManager: KeyboardShortcutManager
    @State private var searchText = ""
    @State private var selectedIndex = 0
    @FocusState private var isSearchFocused: Bool
    
    private var filteredItems: [ClipboardItem] {
        clipboardManager.filteredItems(searchQuery: searchText)
    }
    
    private var pinnedItems: [ClipboardItem] {
        filteredItems.filter { $0.isPinned }
    }
    
    private var unpinnedItems: [ClipboardItem] {
        filteredItems.filter { !$0.isPinned }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            if filteredItems.isEmpty {
                emptyStateView
            } else {
                contentListView
            }
            
            footerView
        }
        .background(VisualEffectBackground())
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        .onAppear {
            isSearchFocused = true
            selectedIndex = 0
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isSearchFocused = true
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "doc.on.clipboard")
                    .font(.title2)
                    .foregroundColor(.secondary)
                
                Text("Clipboard History")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(keyboardManager.currentShortcut)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                
                TextField("Search clipboard history...", text: $searchText)
                    .textFieldStyle(.plain)
                    .focused($isSearchFocused)
                    .onSubmit {
                        if !filteredItems.isEmpty {
                            selectItem(at: selectedIndex)
                        }
                    }
                
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                        selectedIndex = 0
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding()
        .background(.primary.opacity(0.03))
    }
    
    // MARK: - Content List View
    
    private var contentListView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 4) {
                    // Pinned items section
                    if !pinnedItems.isEmpty {
                        pinnedSection
                    }
                    
                    // Recent items section
                    if !unpinnedItems.isEmpty {
                        recentSection
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 8)
            }
            .onChange(of: selectedIndex) { newIndex in
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(newIndex, anchor: .center)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .keyDown)) { notification in
                handleKeyDown(notification)
            }
        }
    }
    
    private var pinnedSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !pinnedItems.isEmpty {
                HStack {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundColor(.orange)
                    
                    Text("Pinned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)
                
                ForEach(Array(pinnedItems.enumerated()), id: \.element.id) { index, item in
                    ClipboardItemView(
                    item: item,
                    isSelected: selectedIndex == index,
                    onSelect: { selectItem(at: index) },
                    onPin: { clipboardManager.togglePin(for: item) },
                    onDelete: { clipboardManager.removeItem(item) }
                )
                .id(index)
                }
            }
        }
    }
    
    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !unpinnedItems.isEmpty && !pinnedItems.isEmpty {
                HStack {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text("Recent")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.top, 8)
            }
            
            ForEach(Array(unpinnedItems.enumerated()), id: \.element.id) { index, item in
                let adjustedIndex = index + pinnedItems.count
                
                ClipboardItemView(
                    item: item,
                    isSelected: selectedIndex == adjustedIndex,
                    onSelect: { selectItem(at: adjustedIndex) },
                    onPin: { clipboardManager.togglePin(for: item) },
                    onDelete: { clipboardManager.removeItem(item) }
                )
                .id(adjustedIndex)
            }
        }
    }
    
    // MARK: - Empty State View
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.6))
            
            VStack(spacing: 4) {
                Text("No clipboard items")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text(searchText.isEmpty ? "Copy something to get started" : "No items match your search")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Footer View
    
    private var footerView: some View {
        HStack {
            if !filteredItems.isEmpty {
                Text("\(filteredItems.count) item\(filteredItems.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 12) {
                KeyboardHintView(key: "↑↓", description: "Navigate")
                KeyboardHintView(key: "⏎", description: "Paste")
                KeyboardHintView(key: "⌘⌫", description: "Delete")
                KeyboardHintView(key: "⎋", description: "Close")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.primary.opacity(0.03))
    }
    
    // MARK: - Helper Methods
    
    private func selectItem(at index: Int) {
        guard index < filteredItems.count else { return }
        
        let item = filteredItems[index]
        clipboardManager.copyToClipboard(item)
        
        // Close overlay and paste
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            closeOverlay()
            simulatePaste()
        }
    }
    
    private func handleKeyDown(_ notification: Notification) {
        guard let event = notification.object as? NSEvent else { return }
        
        switch event.keyCode {
        case 126: // Up arrow
            selectedIndex = max(0, selectedIndex - 1)
        case 125: // Down arrow
            selectedIndex = min(filteredItems.count - 1, selectedIndex + 1)
        case 36: // Enter
            if !filteredItems.isEmpty {
                selectItem(at: selectedIndex)
            }
        case 51: // Delete
            if event.modifierFlags.contains(.command) && !filteredItems.isEmpty {
                let item = filteredItems[selectedIndex]
                clipboardManager.removeItem(item)
                selectedIndex = min(selectedIndex, filteredItems.count - 1)
            }
        default:
            break
        }
    }
    
    private func closeOverlay() {
        if let windowController = NSApp.windows.first(where: { $0 is OverlayWindow })?.windowController as? OverlayWindowController {
            windowController.closeWindow()
        }
    }
    
    private func simulatePaste() {
        let source = CGEventSource(stateID: .hidSystemState)
        
        let keyDownEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)
        keyDownEvent?.flags = .maskCommand
        
        let keyUpEvent = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        keyUpEvent?.flags = .maskCommand
        
        keyDownEvent?.post(tap: .cghidEventTap)
        keyUpEvent?.post(tap: .cghidEventTap)
    }
}

// MARK: - Supporting Views

struct KeyboardHintView: View {
    let key: String
    let description: String
    
    var body: some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(.secondary.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 3))
            
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
