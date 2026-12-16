import AppKit

final class SettingsWindowController: NSObject {
    static let shared = SettingsWindowController()

    private var window: NSWindow?
    private var providerPopup: NSPopUpButton!
    private var baseURLField: NSTextField!
    private var modelField: NSTextField!
    private var visionModelField: NSTextField!
    private var apiKeyField: NSSecureTextField!
    private var maxStepsField: NSTextField!
    private var fpsField: NSTextField!
    private var captureWidthField: NSTextField!
    private var askBeforeRiskyCheckbox: NSButton!
    private var hotkeyLabel: NSTextField!

    func show() {
        if window == nil { build() }
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func refresh() {
        let s = SettingsStore.shared.settings
        providerPopup.selectItem(at: ProviderPreset.allCases.firstIndex(of: s.provider) ?? 0)
        baseURLField.stringValue = s.baseURL
        modelField.stringValue = s.model
        visionModelField.stringValue = s.visionModel ?? ""
        apiKeyField.stringValue = SettingsStore.shared.apiKey ?? ""
        maxStepsField.stringValue = String(s.maxSteps)
        fpsField.stringValue = String(s.fps)
        captureWidthField.stringValue = String(s.captureWidth)
        askBeforeRiskyCheckbox.state = s.askBeforeRisky ? .on : .off
    }

    private func build() {
        providerPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        providerPopup.addItems(withTitles: ProviderPreset.allCases.map { $0.displayName })
        providerPopup.target = self
        providerPopup.action = #selector(providerChanged)

        baseURLField = NSTextField()
        baseURLField.placeholderString = "https://api.deepseek.com"

        modelField = NSTextField()
        modelField.placeholderString = "deepseek-chat"

        visionModelField = NSTextField()
        visionModelField.placeholderString = "Optional (defaults to model)"

        apiKeyField = NSSecureTextField()
        apiKeyField.placeholderString = "API key (stored in Keychain)"

        maxStepsField = integerField()
        fpsField = integerField()
        captureWidthField = integerField()

        askBeforeRiskyCheckbox = NSButton(checkboxWithTitle: "Ask before risky actions", target: nil, action: nil)
        askBeforeRiskyCheckbox.state = .on

        hotkeyLabel = NSTextField(labelWithString: "⌥ Space")

        let saveButton = NSButton(title: "Save", target: self, action: #selector(save))
        saveButton.bezelStyle = .rounded

        let stack = NSStackView(views: [
            row("Provider", providerPopup),
            row("Base URL", baseURLField),
            row("Model", modelField),
            row("Vision model", visionModelField),
            row("API key", apiKeyField),
            row("Max steps", maxStepsField),
            row("Max fps", fpsField),
            row("Capture width", captureWidthField),
            row("Ask before risky", askBeforeRiskyCheckbox),
            row("Hotkey", hotkeyLabel),
            saveButton
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20)
        ])

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 460, height: 480),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "OpenSkydive Settings"
        window.contentView = content
        window.center()
        self.window = window
    }

    private func row(_ labelText: String, _ control: NSView) -> NSStackView {
        let label = NSTextField(labelWithString: labelText)
        label.alignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 140).isActive = true

        control.translatesAutoresizingMaskIntoConstraints = false
        control.widthAnchor.constraint(equalToConstant: 260).isActive = true

        let row = NSStackView(views: [label, control])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 8
        return row
    }

    private func integerField() -> NSTextField {
        let field = NSTextField()
        field.alignment = .left
        return field
    }

    @objc private func providerChanged() {
        guard let preset = ProviderPreset.allCases[safe: providerPopup.indexOfSelectedItem] else { return }
        if !preset.defaultBaseURL.isEmpty {
            baseURLField.stringValue = preset.defaultBaseURL
        }
        if !preset.defaultModel.isEmpty {
            modelField.stringValue = preset.defaultModel
        }
    }

    @objc private func save() {
        guard let preset = ProviderPreset.allCases[safe: providerPopup.indexOfSelectedItem] else { return }
        let visionModel = visionModelField.stringValue.trimmingCharacters(in: .whitespaces)
        SettingsStore.shared.update { settings in
            settings.provider = preset
            settings.baseURL = baseURLField.stringValue.trimmingCharacters(in: .whitespaces)
            settings.model = modelField.stringValue.trimmingCharacters(in: .whitespaces)
            settings.visionModel = visionModel.isEmpty ? nil : visionModel
            settings.maxSteps = Int(maxStepsField.stringValue) ?? settings.maxSteps
            settings.fps = Int(fpsField.stringValue) ?? settings.fps
            settings.captureWidth = Int(captureWidthField.stringValue) ?? settings.captureWidth
            settings.askBeforeRisky = askBeforeRiskyCheckbox.state == .on
        }
        SettingsStore.shared.setAPIKey(apiKeyField.stringValue)
        window?.orderOut(nil)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
