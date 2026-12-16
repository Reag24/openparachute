import AppKit

final class PermissionOnboardingController: NSObject {
    static let shared = PermissionOnboardingController()

    private var window: NSWindow?
    private var screenLabel: NSTextField!
    private var accessibilityLabel: NSTextField!

    func showIfNeeded() {
        if Permissions.allGranted { return }
        show()
    }

    func show() {
        if window == nil { build() }
        refreshStatus()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func build() {
        let title = NSTextField(labelWithString: "OpenSkydive needs two permissions")
        title.font = NSFont.boldSystemFont(ofSize: 16)

        let body = NSTextField(wrappingLabelWithString:
            "OpenSkydive controls the mouse and keyboard and captures your screen while a session is active. " +
            "Grant both permissions, then click Re-check.")
        body.textColor = .secondaryLabelColor

        let screenRow = permissionRow(label: &screenLabel, text: "Screen Recording")
        let accessibilityRow = permissionRow(label: &accessibilityLabel, text: "Accessibility (Input control)")

        let screenButton = NSButton(title: "Open Screen Recording Settings", target: self, action: #selector(openScreenRecording))
        let accessibilityButton = NSButton(title: "Open Accessibility Settings", target: self, action: #selector(openAccessibility))
        let recheckButton = NSButton(title: "Re-check", target: self, action: #selector(recheck))
        let doneButton = NSButton(title: "Done", target: self, action: #selector(done))

        let stack = NSStackView(views: [title, body, screenRow, accessibilityRow, screenButton, accessibilityButton, recheckButton, doneButton])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20)
        ])

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 360),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Permissions"
        window.contentView = content
        window.center()
        self.window = window
    }

    private func permissionRow(label: inout NSTextField!, text: String) -> NSStackView {
        let name = NSTextField(labelWithString: text)
        name.font = NSFont.systemFont(ofSize: 13)
        let status = NSTextField(labelWithString: "●")
        status.font = NSFont.systemFont(ofSize: 14)
        label = status
        let row = NSStackView(views: [status, name])
        row.orientation = .horizontal
        row.spacing = 6
        return row
    }

    private func refreshStatus() {
        screenLabel?.stringValue = Permissions.screenRecordingGranted ? "● Granted" : "● Missing"
        screenLabel?.textColor = Permissions.screenRecordingGranted ? .systemGreen : .systemRed
        accessibilityLabel?.stringValue = Permissions.accessibilityGranted ? "● Granted" : "● Missing"
        accessibilityLabel?.textColor = Permissions.accessibilityGranted ? .systemGreen : .systemRed
    }

    @objc private func openScreenRecording() {
        Permissions.openScreenRecordingSettings()
    }

    @objc private func openAccessibility() {
        Permissions.openAccessibilitySettings()
    }

    @objc private func recheck() {
        refreshStatus()
    }

    @objc private func done() {
        window?.orderOut(nil)
    }
}
