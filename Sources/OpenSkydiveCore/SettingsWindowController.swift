import AppKit

final class SettingsWindowController: NSObject {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    func show() {
        if window == nil {
            let content = NSView(frame: NSRect(x: 0, y: 0, width: 420, height: 200))
            let label = NSTextField(labelWithString: "Settings will appear here.")
            label.frame = NSRect(x: 20, y: 100, width: 380, height: 20)
            label.alignment = .center
            content.addSubview(label)

            window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 420, height: 200),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window?.title = "OpenSkydive Settings"
            window?.contentView = content
            window?.center()
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
