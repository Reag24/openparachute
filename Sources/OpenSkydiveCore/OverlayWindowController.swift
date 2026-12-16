import AppKit

final class OverlayWindowController {
    private var window: NSWindow?
    private var view: OverlayView?

    func show() {
        DispatchQueue.main.async { [weak self] in
            self?.ensureWindow()
            self?.window?.orderFrontRegardless()
        }
    }

    func hide() {
        DispatchQueue.main.async { [weak self] in
            self?.window?.orderOut(nil)
        }
    }

    func clear() {
        DispatchQueue.main.async { [weak self] in
            self?.view?.reset()
        }
    }

    func showText(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureWindow()
            self?.view?.setBubble(text)
        }
    }

    func showAnnotation(text: String, rect: CGRect) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureWindow()
            self?.view?.setAnnotation(text: text, rect: rect)
        }
    }

    func highlight(point: CGPoint) {
        DispatchQueue.main.async { [weak self] in
            self?.ensureWindow()
            self?.view?.setHighlight(point)
        }
    }

    private func ensureWindow() {
        if window != nil { return }
        guard let screen = NSScreen.main else { return }
        let frame = screen.frame
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .statusBar
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let view = OverlayView(frame: frame)
        window.contentView = view
        self.window = window
        self.view = view
        window.orderFrontRegardless()
    }
}

final class OverlayView: NSView {
    private var bubbleText: String?
    private var annotationRect: CGRect?
    private var annotationLabel: String?
    private var highlightPoint: CGPoint?

    func reset() {
        bubbleText = nil
        annotationRect = nil
        annotationLabel = nil
        highlightPoint = nil
        needsDisplay = true
    }

    func setBubble(_ text: String) {
        bubbleText = text.isEmpty ? nil : text
        annotationRect = nil
        annotationLabel = nil
        highlightPoint = nil
        needsDisplay = true
    }

    func setAnnotation(text: String, rect: CGRect) {
        bubbleText = text.isEmpty ? nil : text
        annotationRect = rect
        annotationLabel = text
        highlightPoint = nil
        needsDisplay = true
    }

    func setHighlight(_ point: CGPoint) {
        highlightPoint = point
        annotationRect = nil
        annotationLabel = nil
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        if let rect = annotationRect {
            drawAnnotationBox(rect, label: annotationLabel)
        }
        if let point = highlightPoint {
            drawHighlightCircle(at: point)
        }
        if let text = bubbleText {
            drawBubble(text)
        }
    }

    private func drawAnnotationBox(_ rect: CGRect, label: String?) {
        let path = NSBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), xRadius: 8, yRadius: 8)
        NSColor.systemRed.withAlphaComponent(0.15).setFill()
        path.fill()
        path.lineWidth = 3
        NSColor.systemRed.withAlphaComponent(0.9).setStroke()
        path.stroke()

        if let label, !label.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.boldSystemFont(ofSize: 13),
                .foregroundColor: NSColor.white
            ]
            let padded = " " + label + " "
            let size = (padded as NSString).size(withAttributes: attrs)
            let labelRect = CGRect(
                x: rect.minX,
                y: min(rect.maxY + 6, bounds.maxY - size.height),
                width: size.width + 8,
                height: size.height + 4
            )
            NSColor.systemRed.setFill()
            NSBezierPath(roundedRect: labelRect, xRadius: 6, yRadius: 6).fill()
            (padded as NSString).draw(
                at: NSPoint(x: labelRect.minX + 4, y: labelRect.minY + 2),
                withAttributes: attrs
            )
        }
    }

    private func drawHighlightCircle(at point: CGPoint) {
        let radius: CGFloat = 18
        let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
        let path = NSBezierPath(ovalIn: rect)
        path.lineWidth = 3
        NSColor.systemRed.withAlphaComponent(0.9).setStroke()
        path.stroke()
    }

    private func drawBubble(_ text: String) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: NSColor.white
        ]
        let maxWidth: CGFloat = bounds.width * 0.7
        let textBounds = (text as NSString).boundingRect(
            with: NSSize(width: maxWidth, height: 120),
            options: [.usesLineFragmentOrigin],
            attributes: attrs
        )
        let bubbleWidth = min(maxWidth, textBounds.width) + 24
        let bubbleHeight = textBounds.height + 16
        let bubbleRect = CGRect(
            x: bounds.midX - bubbleWidth / 2,
            y: 40,
            width: bubbleWidth,
            height: bubbleHeight
        )
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: bubbleRect, xRadius: 12, yRadius: 12).fill()
        (text as NSString).draw(
            in: bubbleRect.insetBy(dx: 12, dy: 8),
            withAttributes: attrs
        )
    }
}
