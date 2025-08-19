import Foundation
import AppKit

/**
 * ClipboardItem represents a single item in the clipboard history.
 * Supports text, images, file paths, and rich text with metadata for enhanced functionality.
 *
 * @author GitHub Copilot
 */
struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let content: String
    let type: ClipboardItemType
    let timestamp: Date
    let sourceApp: String?
    let preview: String
    var isPinned: Bool
    let dataSize: Int
    
    enum ClipboardItemType: String, Codable, CaseIterable {
        case text = "text"
        case image = "image"
        case url = "url"
        case filePath = "filePath"
        case richText = "richText"
        case email = "email"
        case phoneNumber = "phoneNumber"
        case unknown = "unknown"
        
        var icon: String {
            switch self {
            case .text: return "doc.text"
            case .image: return "photo"
            case .url: return "link"
            case .filePath: return "folder"
            case .richText: return "textformat"
            case .email: return "envelope"
            case .phoneNumber: return "phone"
            case .unknown: return "questionmark.circle"
            }
        }
        
        var displayName: String {
            switch self {
            case .text: return "Text"
            case .image: return "Image"
            case .url: return "URL"
            case .filePath: return "File Path"
            case .richText: return "Rich Text"
            case .email: return "Email"
            case .phoneNumber: return "Phone"
            case .unknown: return "Unknown"
            }
        }
    }
    
    init(content: String, type: ClipboardItemType? = nil, sourceApp: String? = nil) {
        self.id = UUID()
        self.content = content
        self.type = type ?? Self.detectType(from: content)
        self.timestamp = Date()
        self.sourceApp = sourceApp
        self.preview = Self.generatePreview(from: content, type: self.type)
        self.isPinned = false
        self.dataSize = content.utf8.count
    }
    
    /**
     * Detects the type of clipboard content using regex patterns
     * @param content The clipboard content string
     * @return The detected ClipboardItemType
     */
    private static func detectType(from content: String) -> ClipboardItemType {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Email detection
        let emailRegex = try? NSRegularExpression(pattern: "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$")
        if let emailRegex = emailRegex {
            let range = NSRange(location: 0, length: trimmedContent.utf16.count)
            if emailRegex.firstMatch(in: trimmedContent, options: [], range: range) != nil {
                return .email
            }
        }
        
        // Phone number detection (US format)
        let phoneRegex = try? NSRegularExpression(pattern: "^[\\+]?[1-9]?[0-9]{7,15}$|^\\(?([0-9]{3})\\)?[-. ]?([0-9]{3})[-. ]?([0-9]{4})$")
        if let phoneRegex = phoneRegex {
            let range = NSRange(location: 0, length: trimmedContent.utf16.count)
            if phoneRegex.firstMatch(in: trimmedContent, options: [], range: range) != nil {
                return .phoneNumber
            }
        }
        
        // URL detection
        if let url = URL(string: trimmedContent), 
           url.scheme != nil && (url.scheme == "http" || url.scheme == "https" || url.scheme == "ftp") {
            return .url
        }
        
        // File path detection
        if trimmedContent.hasPrefix("/") || trimmedContent.hasPrefix("~") || trimmedContent.contains("://") {
            let fileManager = FileManager.default
            if fileManager.fileExists(atPath: trimmedContent) {
                return .filePath
            }
        }
        
        // Rich text detection (contains formatting characters)
        if trimmedContent.contains("\n") && trimmedContent.count > 100 {
            return .richText
        }
        
        return .text
    }
    
    /**
     * Generates a preview string for display in the UI
     * @param content The original content
     * @param type The detected type
     * @return A truncated preview string
     */
    private static func generatePreview(from content: String, type: ClipboardItemType) -> String {
        let maxLength = 100
        let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\t", with: " ")
        
        if cleaned.count <= maxLength {
            return cleaned
        }
        
        let truncated = String(cleaned.prefix(maxLength - 3))
        return truncated + "..."
    }
    
    /**
     * Formats the timestamp for display
     * @return Human-readable time string
     */
    var formattedTimestamp: String {
        let formatter = DateFormatter()
        let now = Date()
        let timeInterval = now.timeIntervalSince(timestamp)
        
        if timeInterval < 60 {
            return "Just now"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes)m ago"
        } else if timeInterval < 86400 {
            let hours = Int(timeInterval / 3600)
            return "\(hours)h ago"
        } else {
            formatter.dateFormat = "MMM d"
            return formatter.string(from: timestamp)
        }
    }
    
    /**
     * Formats the data size for display
     * @return Human-readable size string
     */
    var formattedSize: String {
        let bytes = Double(dataSize)
        if bytes < 1024 {
            return "\(dataSize) B"
        } else if bytes < 1024 * 1024 {
            return String(format: "%.1f KB", bytes / 1024)
        } else {
            return String(format: "%.1f MB", bytes / (1024 * 1024))
        }
    }
    
    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        return lhs.id == rhs.id
    }
}

// MARK: - Extensions for enhanced functionality

extension ClipboardItem {
    /**
     * Determines if this item matches a search query
     * @param query The search string
     * @return true if the item matches the search criteria
     */
    func matches(searchQuery query: String) -> Bool {
        guard !query.isEmpty else { return true }
        
        let lowercaseQuery = query.lowercased()
        return content.lowercased().contains(lowercaseQuery) ||
               preview.lowercased().contains(lowercaseQuery) ||
               type.displayName.lowercased().contains(lowercaseQuery) ||
               (sourceApp?.lowercased().contains(lowercaseQuery) ?? false)
    }
    
    /**
     * Creates a copy of this item with updated pinned status
     * @param pinned The new pinned status
     * @return A new ClipboardItem with updated pinned status
     */
    func withPinnedStatus(_ pinned: Bool) -> ClipboardItem {
        var newItem = self
        newItem.isPinned = pinned
        return newItem
    }
}
