import AppKit

final class EscDetector {
    var onDoubleEsc: (() -> Void)?

    private var lastEscTime: Date?
    private var monitors: [Any] = []

    func install() {
        let local = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return event
        }
        if let local { monitors.append(local) }

        let global = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
        }
        if let global { monitors.append(global) }
    }

    func uninstall() {
        for monitor in monitors {
            NSEvent.removeMonitor(monitor)
        }
        monitors.removeAll()
        lastEscTime = nil
    }

    private func handle(_ event: NSEvent) {
        guard event.keyCode == 53 else { return }
        let now = Date()
        if let last = lastEscTime, now.timeIntervalSince(last) < 0.6 {
            lastEscTime = nil
            onDoubleEsc?()
        } else {
            lastEscTime = now
        }
    }
}
