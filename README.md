# mac-utils

Small macOS utilities. Each tool is one Swift file plus a shared cursor badge. No dependencies and no network code.

| Tool | What it does |
| --- | --- |
| [battery-badge](battery-badge/) | Shows a low-battery badge next to the cursor and speaks a warning at critical levels. |
| [meeting-nudge](meeting-nudge/) | Shows a countdown badge next to the cursor before each meeting. A hotkey joins it. |

The badges draw over full-screen apps in their own Spaces. Focus modes can't hide them. Clicks pass through them.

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
   rm ~/Library/LaunchAgents/io.github.flamefractal.<tool>.plist ~/.local/bin/<tool>
   ```
