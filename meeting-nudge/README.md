# meeting-nudge

A meeting countdown badge that follows your cursor.

- Two minutes before a meeting, a blue badge shows its title and a countdown.
- At the start time, the badge turns red and pulses for one minute.
- Press ⌃⌥J to open the meeting link and hide the badge. If the meeting has no link, ⌃⌥J only hides the badge.

It finds Google Meet, Zoom and Teams links in the event's URL, location or notes. To add a service, edit `linkPattern` in `main.swift`. It skips all-day, cancelled and declined events.

## Connect your calendars

meeting-nudge reads the calendars in the macOS Calendar app.

1. Open System Settings > Internet Accounts > Add Account. Add each Google account.
2. Turn on Calendars for each account.
3. Install meeting-nudge. Click Allow when macOS asks for calendar access.

If you missed the prompt, turn on meeting-nudge in System Settings > Privacy & Security > Calendars.

[Install it](../README.md#install) with `./install.sh meeting-nudge`.

## Test

1. Run the binary in test mode:

   ```sh
   ~/.local/bin/meeting-nudge test
   ```

   A fake meeting starts in 30 seconds. ⌃⌥J opens Google Meet.

2. Press Ctrl-C to stop it.
