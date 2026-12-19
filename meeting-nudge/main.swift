import AppKit
import EventKit

let leadTime: TimeInterval = 120
let showAfterStart: TimeInterval = 60
let refreshEvery: TimeInterval = 30
let linkPattern = #"https://(meet\.google\.com/[a-z-]+|[\w.-]*zoom\.us/j/[^\s"<>)]+|teams\.microsoft\.com/(l/meetup-join|meet)/[^\s"<>)]+)"#

struct Meeting {
    let title: String
    let start: Date
    let link: URL?
    // Keyed on the link, so a meeting synced from two accounts opens once.
    var key: String { "\(link?.absoluteString ?? title)|\(start.timeIntervalSince1970)" }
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
var joined: Set<String> = []
var wasSharing = false

// macOS has no public API for "the screen is being captured". This private SkyLight call answers it.
// If a future macOS removes it, the badge shows during shares.
let screenWatcherPresent: (@convention(c) () -> Bool)? = {
    let skylight = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
    return dlsym(skylight, "SLSIsScreenWatcherPresent").map { unsafeBitCast($0, to: (@convention(c) () -> Bool).self) }
}()

func findLink(_ event: EKEvent) -> URL? {
    let text = [event.url?.absoluteString, event.location, event.notes].compactMap { $0 }.joined(separator: " ")
    guard let range = text.range(of: linkPattern, options: .regularExpression) else { return nil }
    return URL(string: String(text[range]))
}

func log(_ message: String) {
    print("\(Date()): \(message)")
    fflush(stdout)
}

func refresh() {
    guard !testMode, EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return }
    let before = upcoming.map(\.start)
    let now = Date()
    let predicate = store.predicateForEvents(withStart: now.addingTimeInterval(-showAfterStart),
                                             end: now.addingTimeInterval(leadTime + refreshEvery), calendars: nil)
    upcoming = store.events(matching: predicate)
        .filter { !$0.isAllDay && $0.status != .canceled }
        .filter { $0.attendees?.first(where: \.isCurrentUser)?.participantStatus != .declined }
        .map { Meeting(title: $0.title ?? "Meeting", start: $0.startDate, link: findLink($0)) }
    if upcoming.map(\.start) != before {
        log("meetings starting soon: \(upcoming.map { "\($0.start)\($0.link == nil ? "" : " with link")" })")
    }
}

func tick() {
    let now = Date()
    let due = upcoming.filter {
        $0.start.timeIntervalSince(now) <= leadTime && now.timeIntervalSince($0.start) <= showAfterStart
    }
    // Open every started meeting that has a link first, so a meeting without one can't hold it back.
    for meeting in due where meeting.start <= now && !joined.contains(meeting.key) {
        guard let link = meeting.link else { continue }
        log("opened \(link.host() ?? "link") for the meeting starting \(meeting.start)")
        NSWorkspace.shared.open(link)
        joined.insert(meeting.key)
    }
    guard let next = due.filter({ !joined.contains($0.key) }).min(by: { $0.start < $1.start }) else {
        badge.hide()
        return
    }
    let title = next.title.count > 30 ? String(next.title.prefix(29)) + "…" : next.title
    let left = Int(next.start.timeIntervalSince(now).rounded(.up))
    // An always-on capture app would keep the badge hidden, so log each change to make that visible.
    let sharing = screenWatcherPresent?() == true
    if sharing != wasSharing {
        log("screen sharing: \(sharing)")
        wasSharing = sharing
    }
    // Hide meeting titles from anyone watching a screen share.
    if sharing {
        badge.hide()
    } else if left > 0 {
        badge.show("📅 \(title) in \(left / 60):\(String(format: "%02d", left % 60))", color: .systemBlue, pulse: false)
    } else {
        badge.show("📅 \(title) now", color: .systemRed, pulse: true)
    }
}

if !testMode {
    store.requestFullAccessToEvents { granted, _ in
        DispatchQueue.main.async {
            log("calendar access granted: \(granted)")
            if granted { refresh() } else {
                log("No calendar access. Allow it in System Settings > Privacy & Security > Calendars.")
            }
        }
    }
    NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { _ in refresh() }
}
// Calendar.app syncs Google slowly, so ask it to fetch new data on every refresh.
Timer.scheduledTimer(withTimeInterval: refreshEvery, repeats: true) { _ in
    store.refreshSourcesIfNecessary()
    refresh()
}
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in tick() }
app.run()
