import AppKit
import Carbon
import EventKit

// Show a countdown badge next to the cursor before each meeting. Ctrl-Option-J joins the meeting.
// It reads the calendars in the macOS Calendar app. It skips all-day, cancelled and declined events.
let leadTime: TimeInterval = 120
let showAfterStart: TimeInterval = 60
let refreshEvery: TimeInterval = 30
let hotKeyLabel = "⌃⌥J"
let linkPattern = #"https://(meet\.google\.com/[a-z-]+|[\w.-]*zoom\.us/j/[^\s"<>]+|teams\.microsoft\.com/l/meetup-join/[^\s"<>]+)"#

struct Meeting {
    let title: String
    let start: Date
    let link: URL?
    var key: String { "\(title)|\(start.timeIntervalSince1970)" }
}

// Run `meeting-nudge test` to show a fake meeting that starts in 30 seconds.
let testMode = CommandLine.arguments.dropFirst().first == "test"

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let badge = CursorBadge()
let store = EKEventStore()
var upcoming: [Meeting] = testMode
    ? [Meeting(title: "Test meeting", start: Date().addingTimeInterval(30), link: URL(string: "https://meet.google.com/"))]
    : []
var handled: Set<String> = []

func findLink(_ event: EKEvent) -> URL? {
    let text = [event.url?.absoluteString, event.location, event.notes].compactMap { $0 }.joined(separator: " ")
    guard let range = text.range(of: linkPattern, options: .regularExpression) else { return nil }
    return URL(string: String(text[range]))
}

func refresh() {
    guard !testMode, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return }
    let now = Date()
    let predicate = store.predicateForEvents(withStart: now.addingTimeInterval(-showAfterStart),
                                             end: now.addingTimeInterval(leadTime + refreshEvery), calendars: nil)
    upcoming = store.events(matching: predicate)
        .filter { !$0.isAllDay && $0.status != .canceled }
        .filter { $0.attendees?.first(where: \.isCurrentUser)?.participantStatus != .declined }
        .map { Meeting(title: $0.title ?? "Meeting", start: $0.startDate, link: findLink($0)) }
}

func nextMeeting() -> Meeting? {
    let now = Date()
    return upcoming
        .filter { !handled.contains($0.key) }
        .filter { $0.start.timeIntervalSince(now) <= leadTime && now.timeIntervalSince($0.start) <= showAfterStart }
        .min { $0.start < $1.start }
}

func tick() {
    guard let next = nextMeeting() else {
        badge.hide()
        return
    }
    var title = next.title.count > 30 ? String(next.title.prefix(29)) + "…" : next.title
    if next.link != nil { title += " · \(hotKeyLabel)" }
    let left = Int(next.start.timeIntervalSinceNow.rounded(.up))
    if left > 0 {
        badge.show("📅 \(title) in \(left / 60):\(String(format: "%02d", left % 60))", color: .systemBlue, pulse: false)
    } else {
        badge.show("📅 \(title) now", color: .systemRed, pulse: true)
    }
}

// The hotkey opens the next meeting's link, or just dismisses the badge if it has none.
func joinNext() {
    guard let next = nextMeeting() else { return }
    if let link = next.link { NSWorkspace.shared.open(link) }
    handled.insert(next.key)
    tick()
}

// A Carbon hotkey needs no Accessibility permission.
var hotKeyRef: EventHotKeyRef?
var hotKeySpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in joinNext(); return noErr }, 1, &hotKeySpec, nil, nil)
RegisterEventHotKey(UInt32(kVK_ANSI_J), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x4D4E4447, id: 1),
                    GetApplicationEventTarget(), 0, &hotKeyRef)

if !testMode {
    store.requestFullAccessToEvents { granted, _ in
        DispatchQueue.main.async {
            if granted { refresh() } else { print("No calendar access. Allow it in System Settings > Privacy & Security > Calendars.") }
        }
    }
    NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { _ in refresh() }
}
Timer.scheduledTimer(withTimeInterval: refreshEvery, repeats: true) { _ in refresh() }
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in tick() }
app.run()
