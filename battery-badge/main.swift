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
let badge = CursorBadge()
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
        badge.hide()
        lastSpoken = nil
        return
    }
    let critical = battery.percent <= criticalLevel
    badge.show("🔋 \(battery.percent)%", color: critical ? .systemRed : .systemOrange, pulse: critical)

    if lastSpoken == nil || (critical && Date().timeIntervalSince(lastSpoken!) >= speakEvery) {
        speak("Battery at \(battery.percent) percent. Plug in now.")
    }
}

// Power events (plug in, unplug, level change) update the badge at once. The timer repeats the warning.
let powerEvents = IOPSNotificationCreateRunLoopSource({ _ in check() }, nil).takeRetainedValue()
CFRunLoopAddSource(CFRunLoopGetMain(), powerEvents, .defaultMode)
Timer.scheduledTimer(withTimeInterval: checkEvery, repeats: true) { _ in check() }
check()
app.run()
