import CoreGraphics
import Foundation

final class InputController {
    private let eventSource = CGEventSource(stateID: .hidSystemState)

    func move(to point: CGPoint, duration: TimeInterval = 0.2) {
        let start = currentMouseLocation()
        let steps = max(1, Int(duration / 0.01))
        for i in 1...steps {
            let t = Double(i) / Double(steps)
            let x = start.x + (point.x - start.x) * t
            let y = start.y + (point.y - start.y) * t
            postMouse(.mouseMoved, at: CGPoint(x: x, y: y), button: .left)
            usleep(10_000)
        }
    }

    func click(at point: CGPoint, button: CGMouseButton = .left, clicks: Int = 1) {
        move(to: point, duration: 0.12)
        let (down, up, _) = mouseTypes(button: button)
        for _ in 0..<max(1, clicks) {
            postMouse(down, at: point, button: button)
            usleep(60_000)
            postMouse(up, at: point, button: button)
            usleep(60_000)
        }
    }

    func doubleClick(at point: CGPoint, button: CGMouseButton = .left) {
        click(at: point, button: button, clicks: 2)
    }

    func drag(from start: CGPoint, to end: CGPoint, button: CGMouseButton = .left, duration: TimeInterval = 0.4) {
        let (down, up, dragged) = mouseTypes(button: button)
        move(to: start, duration: 0.1)
        postMouse(down, at: start, button: button)
        let steps = max(1, Int(duration / 0.01))
        for i in 1...steps {
            let t = Double(i) / Double(steps)
            let x = start.x + (end.x - start.x) * t
            let y = start.y + (end.y - start.y) * t
            postMouse(dragged, at: CGPoint(x: x, y: y), button: button)
            usleep(10_000)
        }
        postMouse(up, at: end, button: button)
    }

    func scroll(dx: Double, dy: Double) {
        if let event = CGEvent(
            scrollWheelEvent2Source: eventSource,
            units: .pixel,
            wheelCount: 2,
            wheel1: Int32(dy),
            wheel2: Int32(dx),
            wheel3: 0
        ) {
            event.post(tap: .cghidEventTap)
        }
    }

    func type(_ text: String) {
        let chunkSize = 20
        var index = text.startIndex
        while index < text.endIndex {
            let end = text.index(index, offsetBy: chunkSize, limitedBy: text.endIndex) ?? text.endIndex
            typeChunk(String(text[index..<end]))
            index = end
        }
    }

    func keyChord(_ chord: KeyChord) {
        postKey(chord.keyCode, flags: chord.modifiers, keyDown: true)
        usleep(40_000)
        postKey(chord.keyCode, flags: chord.modifiers, keyDown: false)
    }

    func keyChordString(_ keys: String) {
        if let chord = KeyChordParser.parse(keys) {
            keyChord(chord)
        }
    }

    func currentMouseLocation() -> CGPoint {
        return CGEvent(source: nil)?.location ?? .zero
    }

    private func typeChunk(_ chunk: String) {
        let units = Array(chunk.utf16)
        guard let down = CGEvent(keyboardEventSource: eventSource, virtualKey: 0, keyDown: true) else { return }
        down.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
        down.post(tap: .cghidEventTap)
        if let up = CGEvent(keyboardEventSource: eventSource, virtualKey: 0, keyDown: false) {
            up.post(tap: .cghidEventTap)
        }
    }

    private func postKey(_ keyCode: CGKeyCode, flags: CGEventFlags, keyDown: Bool) {
        guard let event = CGEvent(keyboardEventSource: eventSource, virtualKey: keyCode, keyDown: keyDown) else { return }
        event.flags = flags
        event.post(tap: .cghidEventTap)
    }

    private func postMouse(_ type: CGEventType, at point: CGPoint, button: CGMouseButton) {
        guard let event = CGEvent(mouseEventSource: eventSource, mouseType: type, mouseCursorPosition: point, mouseButton: button) else { return }
        event.post(tap: .cghidEventTap)
    }

    private func mouseTypes(button: CGMouseButton) -> (down: CGEventType, up: CGEventType, dragged: CGEventType) {
        switch button {
        case .right:
            return (.rightMouseDown, .rightMouseUp, .rightMouseDragged)
        case .center:
            return (.otherMouseDown, .otherMouseUp, .otherMouseDragged)
        default:
            return (.leftMouseDown, .leftMouseUp, .leftMouseDragged)
        }
    }
}
