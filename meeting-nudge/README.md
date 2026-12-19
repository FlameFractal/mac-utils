# meeting-nudge

A meeting countdown badge that follows your cursor.

- Two minutes before a meeting, a blue badge shows its title and a countdown.
- At the start time, it opens the meeting link once and hides the badge.
- If the meeting has no link, the badge turns red and pulses for one minute.
- If it starts up within a minute after a meeting began, it opens the link at once.
- It skips all-day, cancelled and declined events.
- It finds Google Meet, Zoom and Teams links in the event's URL, location or notes. To add a service, edit `linkPattern` in `main.swift`.
- Every 30 seconds it asks Calendar to fetch changes. New and cancelled meetings show up within about 30 seconds.
- While you share or record your screen, the badge hides so viewers don't see meeting titles. It comes back when you stop. The meeting link still opens at the start time.

The screen-share check uses a private macOS call (`SLSIsScreenWatcherPresent`), because macOS has no public one. If a future macOS removes it, the badge shows during shares.

The badge itself is described in the [main README](../README.md#the-cursor-badge).

## Connect your calendars

meeting-nudge reads the calendars in the macOS Calendar app.

1. Open System Settings > Internet Accounts > Add Account. Add each Google account.
2. Turn on Calendars for each account.
3. Install meeting-nudge. Click Allow when macOS asks for calendar access.

If you missed the prompt, turn on meeting-nudge in System Settings > Privacy & Security > Calendars.

Each rebuild makes a new binary, so macOS asks for calendar access again.

[Install it](../README.md#install) with `./install.sh meeting-nudge`.

## Log

The app writes to `~/Library/Logs/io.github.flamefractal.meeting-nudge.log`. It records calendar access, the start times of upcoming meetings, each link it opens and each start or stop of screen sharing. It doesn't record meeting titles. If the badge never shows, check this log for `screen sharing: true`. An always-on screen capture app keeps the badge hidden.

## Test

1. Run the binary in test mode:

   ```sh
   ~/.local/bin/meeting-nudge test
   ```

   A fake meeting starts in 30 seconds. At zero, Google Meet opens.

2. Press Ctrl-C to stop it.
