import SwiftUI

/**
 * ContentView serves as a placeholder main view since this is a menu bar application.
 * The primary interface is the overlay window triggered by keyboard shortcuts.
 *
 * @author GitHub Copilot
 */
struct ContentView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @EnvironmentObject var keyboardManager: KeyboardShortcutManager
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            
            VStack(spacing: 8) {
                Text("Clipboard History")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Your clipboard manager is running in the menu bar")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "keyboard")
                        .foregroundColor(.secondary)
                    
                    Text("Press \(keyboardManager.currentShortcut) to open clipboard history")
                        .font(.body)
                }
                
                HStack {
                    Image(systemName: "menubar.rectangle")
                        .foregroundColor(.secondary)
                    
                    Text("Access recent items from the menu bar")
                        .font(.body)
                }
                
                HStack {
                    Image(systemName: "gearshape")
                        .foregroundColor(.secondary)
                    
                    Text("Configure preferences from the menu")
                        .font(.body)
                }
            }
            .padding()
            .background(.secondary.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            Spacer()
            
            Text("Status: \(clipboardManager.isMonitoring ? "Monitoring clipboard" : "Not monitoring")")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

#if DEBUG
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(ClipboardManager.shared)
            .environmentObject(KeyboardShortcutManager.shared)
    }
}
#endif
