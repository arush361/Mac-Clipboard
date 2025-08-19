import SwiftUI
import AppKit

/**
 * ClipboardItemView displays individual clipboard items in the overlay interface.
 * Provides visual previews, type indicators, and interaction controls.
 *
 * @author GitHub Copilot
 */
struct ClipboardItemView: View {
    let item: ClipboardItem
    let isSelected: Bool
    let onSelect: () -> Void
    let onPin: () -> Void
    let onDelete: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Type icon
            typeIconView
            
            // Content preview
            contentView
            
            Spacer()
            
            // Action buttons (shown on hover)
            if isHovered || isSelected {
                actionButtonsView
            }
            
            // Metadata
            metadataView
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(backgroundView)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .contextMenu {
            contextMenuItems
        }
    }
    
    // MARK: - Type Icon View
    
    private var typeIconView: some View {
        ZStack {
            Circle()
                .fill(typeIconBackground)
                .frame(width: 32, height: 32)
            
            Image(systemName: item.type.icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(typeIconForeground)
        }
    }
    
    private var typeIconBackground: Color {
        switch item.type {
        case .text: return .blue.opacity(0.2)
        case .image: return .green.opacity(0.2)
        case .url: return .purple.opacity(0.2)
        case .filePath: return .orange.opacity(0.2)
        case .richText: return .indigo.opacity(0.2)
        case .email: return .red.opacity(0.2)
        case .phoneNumber: return .cyan.opacity(0.2)
        case .unknown: return .gray.opacity(0.2)
        }
    }
    
    private var typeIconForeground: Color {
        switch item.type {
        case .text: return .blue
        case .image: return .green
        case .url: return .purple
        case .filePath: return .orange
        case .richText: return .indigo
        case .email: return .red
        case .phoneNumber: return .cyan
        case .unknown: return .gray
        }
    }
    
    // MARK: - Content View
    
    private var contentView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                // Pinned indicator
                if item.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                
                // Type label
                Text(item.type.displayName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.secondary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                
                // Source app
                if let sourceApp = item.sourceApp {
                    Text("from \(sourceApp)")
                        .font(.caption)
                        .foregroundColor(.tertiary)
                }
                
                Spacer()
            }
            
            // Content preview
            Text(item.preview)
                .font(.body)
                .foregroundColor(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    // MARK: - Action Buttons View
    
    private var actionButtonsView: some View {
        HStack(spacing: 8) {
            // Pin/Unpin button
            Button {
                onPin()
            } label: {
                Image(systemName: item.isPinned ? "pin.slash" : "pin")
                    .font(.caption)
                    .foregroundColor(item.isPinned ? .orange : .secondary)
            }
            .buttonStyle(.plain)
            .help(item.isPinned ? "Unpin item" : "Pin item")
            
            // Copy button
            Button {
                copyToClipboard()
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Copy to clipboard")
            
            // Delete button
            Button {
                onDelete()
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .help("Delete item")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.secondary.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
    
    // MARK: - Metadata View
    
    private var metadataView: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(item.formattedTimestamp)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(item.formattedSize)
                .font(.caption2)
                .foregroundColor(.tertiary)
        }
    }
    
    // MARK: - Background View
    
    private var backgroundView: some View {
        Group {
            if isSelected {
                Color.accentColor.opacity(0.1)
            } else if isHovered {
                Color.primary.opacity(0.05)
            } else {
                Color.clear
            }
        }
    }
    
    // MARK: - Context Menu
    
    private var contextMenuItems: some View {
        Group {
            Button("Paste") {
                onSelect()
            }
            .keyboardShortcut(.return, modifiers: [])
            
            Button("Copy to Clipboard") {
                copyToClipboard()
            }
            .keyboardShortcut("c", modifiers: .command)
            
            Divider()
            
            Button(item.isPinned ? "Unpin" : "Pin") {
                onPin()
            }
            .keyboardShortcut("p", modifiers: .command)
            
            if item.type == .url {
                Button("Open URL") {
                    openURL()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            
            if item.type == .filePath {
                Button("Reveal in Finder") {
                    revealInFinder()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
            
            Divider()
            
            Button("Delete", role: .destructive) {
                onDelete()
            }
            .keyboardShortcut(.delete, modifiers: .command)
        }
    }
    
    // MARK: - Helper Methods
    
    private func copyToClipboard() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(item.content, forType: .string)
    }
    
    private func openURL() {
        guard item.type == .url, let url = URL(string: item.content) else { return }
        NSWorkspace.shared.open(url)
    }
    
    private func revealInFinder() {
        guard item.type == .filePath else { return }
        
        let url = URL(fileURLWithPath: item.content)
        if FileManager.default.fileExists(atPath: url.path) {
            NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: "")
        }
    }
}

// MARK: - Preview Support

#if DEBUG
struct ClipboardItemView_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            ClipboardItemView(
                item: ClipboardItem(content: "Hello, this is a sample text that demonstrates how the clipboard item view looks with different types of content.", type: .text, sourceApp: "Xcode"),
                isSelected: false,
                onSelect: {},
                onPin: {},
                onDelete: {}
            )
            
            ClipboardItemView(
                item: ClipboardItem(content: "https://www.apple.com", type: .url, sourceApp: "Safari"),
                isSelected: true,
                onSelect: {},
                onPin: {},
                onDelete: {}
            )
            
            ClipboardItemView(
                item: ClipboardItem(content: "/Users/username/Documents/important-file.pdf", type: .filePath, sourceApp: "Finder").withPinnedStatus(true),
                isSelected: false,
                onSelect: {},
                onPin: {},
                onDelete: {}
            )
        }
        .padding()
        .frame(width: 500)
        .background(Color(.windowBackgroundColor))
    }
}
#endif
