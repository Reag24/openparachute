import AppKit
import ApplicationServices
import CoreGraphics

enum Permissions {
    static var screenRecordingGranted: Bool {
        CGPreflightScreenCaptureAccess()
    }

    static var accessibilityGranted: Bool {
        AXIsProcessTrusted()
    }

    static var allGranted: Bool {
        screenRecordingGranted && accessibilityGranted
    }

    static func openScreenRecordingSettings() {
        openSystemSettings(pane: "com.apple.preference.security?Privacy_ScreenCapture")
    }

    static func openAccessibilitySettings() {
        openSystemSettings(pane: "com.apple.preference.security?Privacy_Accessibility")
    }

    private static func openSystemSettings(pane: String) {
        guard let url = URL(string: "x-apple.systempreferences:\(pane)") else { return }
        NSWorkspace.shared.open(url)
    }
}
