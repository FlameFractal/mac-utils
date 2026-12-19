import AppKit

// A small rounded label that follows the mouse cursor. Clicks pass through it.
final class CursorBadge {
    private let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
    private let box = NSView()
    private let label = NSTextField(labelWithString: "")
    private let height: CGFloat = 30
    private var pulse = false

    init() {
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.ignoresMouseEvents = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true

        box.wantsLayer = true
        box.layer?.cornerRadius = height / 2
        label.font = .boldSystemFont(ofSize: 15)
        label.textColor = .white
        box.addSubview(label)
        panel.contentView = box

        // Mouse-move events don't need Accessibility permission. Key events would.
        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged]) { [weak self] _ in
            self?.follow()
        }
    }

    func show(_ text: String, color: NSColor, pulse: Bool) {
        box.layer?.backgroundColor = color.cgColor
        if label.stringValue != text {
            label.stringValue = text
            label.sizeToFit()
            let size = NSSize(width: label.frame.width + 24, height: height)
            panel.setContentSize(size)
            box.frame = NSRect(origin: .zero, size: size)
            label.frame.origin = NSPoint(x: 12, y: (height - label.frame.height) / 2)
        }
        if pulse != self.pulse {
            self.pulse = pulse
            if pulse {
                let fade = CABasicAnimation(keyPath: "opacity")
                fade.fromValue = 1
                fade.toValue = 0.4
                fade.duration = 0.5
                fade.autoreverses = true
                fade.repeatCount = .infinity
                box.layer?.add(fade, forKey: "pulse")
            } else {
                box.layer?.removeAnimation(forKey: "pulse")
            }
        }
        if !panel.isVisible {
            panel.orderFrontRegardless()
            follow()
        }
    }

    func hide() {
        panel.orderOut(nil)
    }

    // Keep the badge below and to the right of the cursor, inside the screen the cursor is on.
    private func follow() {
        guard panel.isVisible else { return }
        let mouse = NSEvent.mouseLocation
        let size = panel.frame.size
        var origin = NSPoint(x: mouse.x + 18, y: mouse.y - size.height - 18)
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) {
            let f = screen.visibleFrame
            origin.x = min(max(origin.x, f.minX), f.maxX - size.width)
            origin.y = min(max(origin.y, f.minY), f.maxY - size.height)
        }
        panel.setFrameOrigin(origin)
    }
}
