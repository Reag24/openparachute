import AppKit
import CoreGraphics
import Foundation

final class SessionController {
    private let capture = ScreenCaptureService()
    private let input = InputController()
    private let overlay = OverlayWindowController()

    private(set) var isRunning = false
    var onStatusChange: ((String) -> Void)?
    var onCostChange: ((String) -> Void)?
    var onFinished: (() -> Void)?

    private var agentTask: Task<Void, Never>?
    private var stopRequested = false
    private var totalPromptTokens = 0
    private var totalCompletionTokens = 0

    func start(goal: String) {
        guard !isRunning else { return }
        isRunning = true
        stopRequested = false
        totalPromptTokens = 0
        totalCompletionTokens = 0
        status("Starting…")
        overlay.show()

        agentTask = Task { [weak self] in
            await self?.run(goal: goal)
        }
    }

    func stop() {
        stopRequested = true
        agentTask?.cancel()
        capture.stop()
        isRunning = false
        overlay.clear()
        status("Idle")
    }

    private func run(goal: String) async {
        let config = SettingsStore.shared.settings
        guard let apiKey = SettingsStore.shared.apiKey, !apiKey.isEmpty else {
            status("No API key configured — open Settings.")
            finish()
            return
        }

        capture.targetWidth = CGFloat(config.captureWidth)
        capture.fps = config.fps
        capture.start()
        let client = OpenAIClient(baseURL: config.baseURL, apiKey: apiKey, model: config.model)

        var messages: [ChatMessage] = [
            ChatMessage(role: "system", content: [.text(Self.systemPrompt)]),
            ChatMessage(role: "user", content: [.text(goal)])
        ]

        let startTime = Date()
        let maxSteps = config.maxSteps
        let maxDuration: TimeInterval = 600

        var step = 0
        while isRunning && !stopRequested && !Task.isCancelled {
            step += 1
            if step > maxSteps {
                status("Reached max steps.")
                break
            }
            if Date().timeIntervalSince(startTime) > maxDuration {
                status("Reached time limit.")
                break
            }

            status("Capturing screen…")
            let frame = capture.currentFrame ?? capture.waitForFrame(timeout: .now() + 3)
            guard let jpeg = frame else {
                status("Waiting for screen capture…")
                continue
            }

            messages.append(ChatMessage(role: "user", content: [
                .text("Here is the current screen. Decide the next single action and reply with JSON only."),
                .image(base64: jpeg.base64EncodedString(), mediaType: "image/jpeg")
            ]))

            status("Thinking (step \(step)/\(maxSteps))…")
            let result: ChatResult
            do {
                result = try await client.chatCompletion(messages: messages)
            } catch {
                status("Request failed: \(error.localizedDescription)")
                if stopRequested || Task.isCancelled { break }
                continue
            }

            messages.append(ChatMessage(role: "assistant", content: [.text(result.content)]))
            totalPromptTokens += result.promptTokens
            totalCompletionTokens += result.completionTokens
            updateCost(config)

            let actions = ActionParser.parse(result.content)
            if actions.isEmpty {
                status("Couldn't parse an action; retrying…")
                continue
            }

            var shouldStop = false
            for action in actions {
                if !isRunning || stopRequested || Task.isCancelled {
                    shouldStop = true
                    break
                }
                let outcome = await execute(action, config: config)
                if outcome == .stop {
                    shouldStop = true
                    break
                }
            }
            if shouldStop { break }
        }

        finish()
    }

    private func finish() {
        capture.stop()
        isRunning = false
        overlay.clear()
        status("Idle")
        onFinished?()
    }

    private func execute(_ action: AgentAction, config: Settings) async -> ExecuteOutcome {
        if config.askBeforeRisky && SafetyMatcher.isDestructive(action) {
            let approved = await confirmDestructive(action)
            if !approved {
                status("Risky action cancelled by user.")
                return .stop
            }
        }

        let scaler = coordinateScaler()
        let before = input.currentMouseLocation()

        switch action {
        case .click(let x, let y, let button, let clicks):
            let point = scaler.toScreenPoint(x: x, y: y)
            input.click(at: point, button: mouseButton(button), clicks: clicks)
            overlay.highlight(point: point)
        case .move(let x, let y):
            input.move(to: scaler.toScreenPoint(x: x, y: y))
        case .type(let text):
            input.type(text)
            if userMovedMouse(from: before) { return .stop }
        case .key(let keys):
            input.keyChordString(keys)
            if userMovedMouse(from: before) { return .stop }
        case .scroll(let dx, let dy):
            input.scroll(dx: dx, dy: dy)
        case .wait(let ms):
            try? await Task.sleep(nanoseconds: UInt64(max(0, ms)) * 1_000_000)
            if userMovedMouse(from: before) { return .stop }
        case .annotate(let text, let box):
            if let box {
                overlay.showAnnotation(text: text, rect: scaler.toScreenRect(x: box.origin.x, y: box.origin.y, width: box.width, height: box.height))
            } else {
                overlay.showText(text)
            }
        case .done(let summary):
            status("Done: \(summary)")
            overlay.showText(summary)
            return .stop
        }

        return .ok
    }

    private func userMovedMouse(from start: CGPoint) -> Bool {
        let distance = hypot(input.currentMouseLocation().x - start.x, input.currentMouseLocation().y - start.y)
        if distance > 40 {
            status("Interrupted by mouse movement.")
            return true
        }
        return false
    }

    private func coordinateScaler() -> CoordinateScaler {
        let captureSize = capture.capturedPixelSize
        let size = captureSize != .zero ? captureSize : CGSize(width: SettingsStore.shared.settings.captureWidth, height: 800)
        let frame = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        return CoordinateScaler(captureSize: size, screenFrame: frame)
    }

    private func mouseButton(_ name: String) -> CGMouseButton {
        switch name.lowercased() {
        case "right": return .right
        case "center", "middle": return .center
        default: return .left
        }
    }

    private func confirmDestructive(_ action: AgentAction) async -> Bool {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                let alert = NSAlert()
                alert.messageText = "Confirm risky action"
                alert.informativeText = Self.describe(action)
                alert.alertStyle = .warning
                alert.addButton(withTitle: "Continue")
                alert.addButton(withTitle: "Cancel")
                let approved = alert.runModal() == .alertFirstButtonReturn
                continuation.resume(returning: approved)
            }
        }
    }

    private func updateCost(_ config: Settings) {
        let cost = Double(totalPromptTokens) / 1000 * config.inputPricePer1K
            + Double(totalCompletionTokens) / 1000 * config.outputPricePer1K
        guard cost > 0 else {
            onCostChangeOnMain("")
            return
        }
        onCostChangeOnMain(String(format: "$%.4f", cost))
    }

    private func status(_ text: String) {
        DispatchQueue.main.async { [weak self] in self?.onStatusChange?(text) }
    }

    private func onCostChangeOnMain(_ text: String) {
        DispatchQueue.main.async { [weak self] in self?.onCostChange?(text) }
    }

    private static func describe(_ action: AgentAction) -> String {
        switch action {
        case .type(let text): return "Type: \"\(text)\""
        case .key(let keys): return "Press keys: \(keys)"
        case .annotate(let text, _): return "\(text)"
        case .done(let summary): return summary
        case .click(let x, let y, _, let clicks): return "Click (\(Int(x)), \(Int(y))) ×\(clicks)"
        case .move(let x, let y): return "Move mouse to (\(Int(x)), \(Int(y)))"
        case .scroll(let dx, let dy): return "Scroll dx=\(dx) dy=\(dy)"
        case .wait(let ms): return "Wait \(ms) ms"
        }
    }

    private enum ExecuteOutcome {
        case ok
        case stop
    }

    private static let systemPrompt = """
    You are OpenSkydive, a macOS desktop automation agent. You can see the user's screen and control \
    the mouse and keyboard to accomplish a goal.

    Each turn you receive a screenshot of the current screen. Respond with exactly one JSON action (no \
    prose, no markdown). Use only these actions:

    {"action":"click","x":<px>,"y":<px>,"button":"left","clicks":1}
    {"action":"move","x":<px>,"y":<px>}
    {"action":"type","text":"<text>"}
    {"action":"key","keys":"<mods+key>"}   (e.g. "cmd+s", "enter", "shift+tab")
    {"action":"scroll","dx":0,"dy":-300}
    {"action":"wait","ms":500}
    {"action":"annotate","text":"<note>","box":[x,y,w,h]}
    {"action":"done","summary":"<what was accomplished>"}

    Coordinates are pixels in the screenshot, with (0,0) at the top-left. Only click visible, meaningful \
    targets. Break the goal into small steps. When the goal is complete, reply with "done". Never invent \
    UI elements that are not visible in the screenshot.
    """
}
