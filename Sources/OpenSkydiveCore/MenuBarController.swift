import AppKit

final class MenuBarController: NSObject {
    private var statusItem: NSStatusItem!
    private let startItem = NSMenuItem(title: "Start Session", action: #selector(toggle), keyEquivalent: "")
    private let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
    private let quitItem = NSMenuItem(title: "Quit OpenSkydive", action: #selector(quit), keyEquivalent: "q")

    var onToggleSession: (() -> Void)?
    var onOpenSettings: (() -> Void)?
    var onQuit: (() -> Void)?

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "cursorarrow.click.2", accessibilityDescription: "OpenSkydive")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        startItem.target = self
        settingsItem.target = self
        quitItem.target = self
        menu.addItem(startItem)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(settingsItem)
        menu.addItem(quitItem)
        statusItem.menu = menu
    }

    func setRunning(_ running: Bool) {
        startItem.title = running ? "Stop Session" : "Start Session"
    }

    func setStatus(_ text: String) {
        statusItem.button?.toolTip = "OpenSkydive — \(text)"
    }

    @objc private func toggle() {
        onToggleSession?()
    }

    @objc private func openSettings() {
        onOpenSettings?()
    }

    @objc private func quit() {
        onQuit?()
    }
}
