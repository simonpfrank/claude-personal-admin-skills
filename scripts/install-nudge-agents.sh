#!/bin/bash
# install-nudge-agents.sh
# Installs nudge LaunchAgents that fire nudge.py at scheduled times.
# Generates plists with your actual paths — no manual editing needed.
#
# Only install on ONE machine — running on two machines creates duplicate nudges.
#
# Usage: bash install-nudge-agents.sh

set -e

SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
PYTHON_PATH="$HOME/.claude/skills-venv/bin/python3"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
LABEL_PREFIX="com.$(whoami).nudge"

if [ ! -f "$PYTHON_PATH" ]; then
    echo "ERROR: Python not found at $PYTHON_PATH"
    echo "Run: python3 -m venv ~/.claude/skills-venv && ~/.claude/skills-venv/bin/pip install pyobjc-framework-EventKit"
    exit 1
fi

echo "Installing nudge LaunchAgents"
echo "  Scripts: $SCRIPTS_DIR"
echo "  Python:  $PYTHON_PATH"
echo ""

for schedule in "morning:11:0" "afternoon:14:30"; do
    name="${schedule%%:*}"
    rest="${schedule#*:}"
    hour="${rest%%:*}"
    minute="${rest#*:}"

    label="${LABEL_PREFIX}-${name}"
    dst="$LAUNCH_AGENTS_DIR/${label}.plist"

    launchctl unload "$dst" 2>/dev/null || true

    cat > "$dst" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${label}</string>
    <key>ProgramArguments</key>
    <array>
        <string>${PYTHON_PATH}</string>
        <string>${SCRIPTS_DIR}/nudge.py</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>${hour}</integer>
        <key>Minute</key>
        <integer>${minute}</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>/tmp/nudge-${name}.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/nudge-${name}.log</string>
</dict>
</plist>
PLIST

    launchctl load "$dst"
    echo "Loaded: ${label} (${hour}:$(printf '%02d' ${minute}))"
done

echo ""
echo "Done. Nudges will fire at 11:00am and 2:30pm daily."
echo "To uninstall: launchctl unload ~/Library/LaunchAgents/${LABEL_PREFIX}-*.plist"
