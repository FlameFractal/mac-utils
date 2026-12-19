#!/bin/sh
# Build one tool and start it at login with launchd. Usage: ./install.sh battery-badge
set -eu

tool=${1:?usage: ./install.sh <tool>}
repo=$(cd "$(dirname "$0")" && pwd)
label="io.github.flamefractal.$tool"
bin="$HOME/.local/bin/$tool"
plist="$HOME/Library/LaunchAgents/$label.plist"

mkdir -p "$HOME/.local/bin" "$HOME/Library/LaunchAgents"
# The embedded Info.plist names the binary for macOS privacy prompts.
swiftc -O "$repo/$tool/main.swift" "$repo"/shared/*.swift -o "$bin" \
  -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$repo/$tool/Info.plist"

cat > "$plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$label</string>
  <key>ProgramArguments</key>
  <array>
    <string>$bin</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
</dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)/$label" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$plist"
echo "$tool is running and starts at login."
