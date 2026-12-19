# battery-badge

A low-battery badge that follows your cursor.

- At 5% or lower on battery, an orange badge follows the cursor and a voice warns you once.
- At 2% or lower, the badge turns red and pulses. The voice repeats every minute.
- When you plug in, the badge goes away at once. It reacts to power events and doesn't wait for a timer.

To change the levels, edit the constants at the top of `main.swift`. Then install again.

The badge itself is described in the [main README](../README.md#the-cursor-badge).

[Install it](../README.md#install) with `./install.sh battery-badge`.

## Test

1. Run the binary with a fake battery level:

   ```sh
   ~/.local/bin/battery-badge 2
   ```

2. Press Ctrl-C to stop it.
