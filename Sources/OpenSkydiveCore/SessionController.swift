import Foundation

final class SessionController {
    private(set) var isRunning = false
    var onStatusChange: ((String) -> Void)?

    func start(goal: String) {
        isRunning = true
        onStatusChange?("Starting…")
    }

    func stop() {
        isRunning = false
        onStatusChange?("Idle")
    }
}
