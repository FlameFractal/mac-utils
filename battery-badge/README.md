# battery-badge

A low-battery badge that follows your cursor. Focus modes can't hide it.

- At 5% or lower on battery, an orange badge follows the cursor and a voice warns you once.
- At 2% or lower, the badge turns red and pulses. The voice repeats every minute.
- When you plug in, the badge goes away.

Clicks pass through the badge. The app has no network code and no settings. To change the levels, edit the constants at the top of `main.swift`.

## Install

You need the Xcode command line tools (`xcode-select --install`).

1. Run the install script:

   ```sh
   ./install.sh
   ```

   It builds `~/.local/bin/battery-badge` and starts it at login with a launchd agent.

## Test

1. Run the binary with a fake battery level:

   ```sh
   ~/.local/bin/battery-badge 2
   ```

2. Press Ctrl-C to stop it.

## Uninstall

1. Stop the launchd agent:

   ```sh
   launchctl bootout gui/$(id -u)/io.github.flamefractal.battery-badge
   ```

2. Delete the files:

   ```sh
   rm ~/Library/LaunchAgents/io.github.flamefractal.battery-badge.plist ~/.local/bin/battery-badge
   ```
