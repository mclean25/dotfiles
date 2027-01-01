#!/usr/bin/env bash
set -euo pipefail

app=/Applications/Tinycast.app
[[ -d "$app" ]] || { echo "Install Tinycast first." >&2; exit 1; }
if pgrep -x Tinycast >/dev/null; then
    osascript -e 'tell application id "com.abueammar.tinycast" to quit'
fi

# Tinycast 0.23 stores a Codable HotKeyBinding. Space = 49, Carbon cmdKey = 256.
defaults write com.abueammar.tinycast hotkey.togglePalette -string \
    '{"combo":{"_0":{"carbonKeyCode":49,"carbonModifiers":256}}}'

# Disable only Show Spotlight Search, leaving Finder search and other shortcuts alone.
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
    '<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array></dict></dict>'
activate=/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings
if [[ -x "$activate" ]]; then "$activate" -u; fi

# Keep the launcher available after login.
mkdir -p "$HOME/Library/LaunchAgents"
agent="$HOME/Library/LaunchAgents/local.tinycast.launch.plist"
cat > "$agent" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>Label</key><string>local.tinycast.launch</string>
  <key>ProgramArguments</key>
  <array><string>/usr/bin/open</string><string>-g</string><string>/Applications/Tinycast.app</string></array>
  <key>RunAtLoad</key><true/>
</dict></plist>
PLIST
plutil -lint "$agent"
open -g "$app"
