import AppKit
import CoreGraphics

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public override init() { super.init() }
    private let menuBar = MenuBarController()
    private let hotkey = HotkeyManager()
    private let controlBar = ControlBarController()
    private let session = SessionController()
    private let escDetector = EscDetector()

    public func applicationDidFinishLaunching(_ notification: Notification) {
        menuBar.onToggleSession = { [weak self] in self?.toggleSession() }
        menuBar.onOpenSettings = { [weak self] in self?.openSettings() }
        menuBar.onQuit = { NSApp.terminate(nil) }

        controlBar.onStart = { [weak self] goal in self?.startSession(goal: goal) }
        controlBar.onStop = { [weak self] in self?.stopSession() }

        hotkey.onHotkey = { [weak self] in self?.toggleSession() }

        escDetector.onDoubleEsc = { [weak self] in self?.stopSession() }

        session.onStatusChange = { [weak self] text in
            self?.controlBar.setStatus(text)
            self?.menuBar.setStatus(text)
        }
        session.onCostChange = { [weak self] text in
            self?.controlBar.setCost(text)
        }
        session.onFinished = { [weak self] in
            self?.stopSession()
        }

        menuBar.setup()
        hotkey.install()
        escDetector.install()
        controlBar.show()
        PermissionOnboardingController.shared.showIfNeeded()
    }

    public func applicationWillTerminate(_ notification: Notification) {
        session.stop()
        hotkey.uninstall()
        escDetector.uninstall()
    }

    private func toggleSession() {
        if session.isRunning {
            stopSession()
        } else {
            controlBar.focusInput()
        }
    }

    private func startSession(goal: String) {
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        session.start(goal: trimmed)
        menuBar.setRunning(true)
        controlBar.setRunning(true)
    }

    private func stopSession() {
        session.stop()
        menuBar.setRunning(false)
        controlBar.setRunning(false)
    }

    private func openSettings() {
        SettingsWindowController.shared.show()
    }
}
