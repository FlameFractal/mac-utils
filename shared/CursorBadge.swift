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
        // Ask screen sharing and recordings to leave the badge out. Not every capture tool honours this.
        panel.sharingType = .none

        box.wantsLayer = true
        box.layer?.cornerRadius = height / 2
        label.font = .boldSystemFont(ofSize: 15)
        label.textColor = .white
        box.addSubview(label)
        panel.contentView = box

        Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in self?.follow() }
    }

    func show(_ text: String, color: NSColor, pulse: Bool) {
        self.pulse = pulse
        box.layer?.backgroundColor = color.cgColor
        if label.stringValue != text {
            label.stringValue = text
            label.sizeToFit()
            let size = NSSize(width: label.frame.width + 24, height: height)
            panel.setContentSize(size)
            box.frame = NSRect(origin: .zero, size: size)
            label.frame.origin = NSPoint(x: 12, y: (height - label.frame.height) / 2)
        }
        panel.orderFrontRegardless()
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
        panel.alphaValue = pulse ? 0.6 + 0.4 * abs(sin(Date().timeIntervalSince1970 * 3)) : 1
    }
}
