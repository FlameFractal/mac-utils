import AppKit
import IOKit.ps

// Show a badge next to the cursor when the battery is low.
// At the critical level the badge pulses and a spoken warning repeats.
let warnLevel = 5
let criticalLevel = 2
let speakEvery: TimeInterval = 60
let checkEvery: TimeInterval = 15

// Pass a number to fake the battery level for testing, e.g. `battery-badge 2`.
let fakeLevel = CommandLine.arguments.dropFirst().first.flatMap { Int($0) }

func readBattery() -> (percent: Int, onBattery: Bool)? {
    if let fakeLevel { return (fakeLevel, true) }
    let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
    let sources = IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef]
    for source in sources {
        guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
              desc[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
              let current = desc[kIOPSCurrentCapacityKey] as? Int,
              let max = desc[kIOPSMaxCapacityKey] as? Int, max > 0
        else { continue }
        let onBattery = desc[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue
        return (current * 100 / max, onBattery)
    }
    return nil
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let label = NSTextField(labelWithString: "")
label.font = .boldSystemFont(ofSize: 15)
label.textColor = .white
label.alignment = .center

let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 96, height: 30),
                    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
panel.level = .screenSaver
panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
panel.ignoresMouseEvents = true
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true

let box = NSView(frame: panel.contentRect(forFrameRect: panel.frame))
box.wantsLayer = true
box.layer?.cornerRadius = 15
label.frame = box.bounds.insetBy(dx: 6, dy: 5)
box.addSubview(label)
panel.contentView = box

var critical = false
var lastSpoken: Date?

func speak(_ text: String) {
    let say = Process()
    say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
    say.arguments = [text]
    try? say.run()
    lastSpoken = Date()
}

func check() {
    guard let battery = readBattery(), battery.onBattery, battery.percent <= warnLevel else {
        panel.orderOut(nil)
        lastSpoken = nil
        return
    }
    critical = battery.percent <= criticalLevel
    label.stringValue = "🔋 \(battery.percent)%"
    box.layer?.backgroundColor = (critical ? NSColor.systemRed : NSColor.systemOrange).cgColor
    panel.orderFrontRegardless()

    let text = "Battery at \(battery.percent) percent. Plug in now."
    if lastSpoken == nil || (critical && Date().timeIntervalSince(lastSpoken!) >= speakEvery) {
        speak(text)
    }
}

// Keep the badge below and to the right of the cursor, inside the screen the cursor is on.
func follow() {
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
    panel.alphaValue = critical ? 0.6 + 0.4 * abs(sin(Date().timeIntervalSince1970 * 3)) : 1
}

// Power events (plug in, unplug, level change) update the badge at once. The timer repeats the warning.
let powerEvents = IOPSNotificationCreateRunLoopSource({ _ in check() }, nil).takeRetainedValue()
CFRunLoopAddSource(CFRunLoopGetMain(), powerEvents, .defaultMode)
Timer.scheduledTimer(withTimeInterval: checkEvery, repeats: true) { _ in check() }
Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { _ in follow() }
check()
app.run()
