import AppKit

final class ControlBarController: NSObject {
    private var panel: NSPanel!
    private var textField: NSTextField!
    private var startButton: NSButton!
    private var micButton: NSButton!
    private var costLabel: NSTextField!
    private var statusLabel: NSTextField!
    private var stopButton: NSButton!

    var onStart: ((String) -> Void)?
    var onStop: (() -> Void)?

    func show() {
        if panel == nil { build() }
        positionOnScreen()
        panel.orderFrontRegardless()
    }

    func hide() {
        panel?.orderOut(nil)
    }

    func focusInput() {
        show()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
        textField.becomeFirstResponder()
    }

    func setStatus(_ text: String) {
        statusLabel?.stringValue = text
    }

    func setCost(_ text: String) {
        costLabel?.stringValue = text
        costLabel?.isHidden = text.isEmpty
    }

    func setRunning(_ running: Bool) {
        startButton?.isEnabled = !running
        textField?.isEnabled = !running
        stopButton?.isEnabled = running
    }

    func setMicEnabled(_ enabled: Bool) {
        micButton?.isHidden = !enabled
    }

    private func build() {
        let width: CGFloat = 640
        let height: CGFloat = 56
        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isFloatingPanel = true

        let content = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        content.wantsLayer = true
        content.layer?.cornerRadius = 14
        content.layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.95).cgColor
        content.layer?.borderWidth = 1
        content.layer?.borderColor = NSColor.separatorColor.cgColor

        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])

        textField = NSTextField()
        textField.placeholderString = "Describe a goal…"
        textField.target = self
        textField.action = #selector(startPressed)
        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.widthAnchor.constraint(greaterThanOrEqualToConstant: 240).isActive = true

        startButton = NSButton(title: "Start", target: self, action: #selector(startPressed))
        startButton.bezelStyle = .rounded
        startButton.keyEquivalent = "\r"

        micButton = NSButton()
        micButton.bezelStyle = .texturedRounded
        micButton.image = NSImage(systemSymbolName: "mic", accessibilityDescription: "Microphone")
        micButton.setButtonType(.toggle)
        micButton.isHidden = true

        costLabel = NSTextField(labelWithString: "")
        costLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        costLabel.textColor = .secondaryLabelColor
        costLabel.isHidden = true

        statusLabel = NSTextField(labelWithString: "Idle")
        statusLabel.font = NSFont.systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail

        stopButton = NSButton(title: "Stop", target: self, action: #selector(stopPressed))
        stopButton.bezelStyle = .rounded
        stopButton.isEnabled = false

        stack.addArrangedSubview(textField)
        stack.addArrangedSubview(startButton)
        stack.addArrangedSubview(micButton)
        stack.addArrangedSubview(costLabel)
        stack.addArrangedSubview(statusLabel)
        stack.addArrangedSubview(stopButton)

        textField.setContentHuggingPriority(.defaultLow, for: .horizontal)
        statusLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        panel.contentView = content
    }

    private func positionOnScreen() {
        guard let screen = NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let x = visible.midX - size.width / 2
        let y = visible.maxY - size.height - 24
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    @objc private func startPressed() {
        onStart?(textField.stringValue)
    }

    @objc private func stopPressed() {
        onStop?()
    }
}
