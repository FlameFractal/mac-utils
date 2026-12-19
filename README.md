# mac-utils

Small macOS utilities. Each tool is one Swift file plus a shared cursor badge. They have no dependencies and make no network calls of their own.

| Tool | What it does |
| --- | --- |
| [battery-badge](battery-badge/) | Shows a low-battery badge next to the cursor and speaks a warning at critical levels. |
| [meeting-nudge](meeting-nudge/) | Shows a countdown badge next to the cursor before each meeting, then opens the meeting link. |

## The cursor badge

Both tools use the same badge (`shared/CursorBadge.swift`).

- It follows the mouse smoothly. It moves on mouse events, so it uses no CPU while the mouse is still.
- It shows over full-screen apps in their own Spaces, without switching Spaces.
- Focus modes can't hide it, because it is a window and not a notification.
- It never takes focus, and clicks pass through it.
- It stays inside the screen the cursor is on, so it doesn't go off the edge.

## Install

You need the Xcode command line tools (`xcode-select --install`).

1. Run the install script with the tool name:

   ```sh
   ./install.sh battery-badge
   ```

   It builds `~/.local/bin/<tool>` and starts it at login with a launchd agent.

## Uninstall

1. Stop the launchd agent:

   ```sh
   launchctl bootout gui/$(id -u)/io.github.flamefractal.<tool>
   ```

2. Delete the files:

   ```sh
   rm ~/Library/LaunchAgents/io.github.flamefractal.<tool>.plist ~/.local/bin/<tool> ~/Library/Logs/io.github.flamefractal.<tool>.log
   ```
