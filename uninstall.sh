#!/bin/bash
# Enhanced Claude Code Statusline - Uninstaller

set -e

SCRIPTS_DIR="$HOME/.claude/scripts"
SETTINGS_FILE="$HOME/.claude/settings.json"

echo "Uninstalling Enhanced Claude Code Statusline..."

# Remove the scripts
if [ -f "$SCRIPTS_DIR/enhanced-statusline.sh" ]; then
    rm "$SCRIPTS_DIR/enhanced-statusline.sh"
    echo "Removed statusline script"
fi
if [ -f "$SCRIPTS_DIR/5hour-usage.py" ]; then
    rm "$SCRIPTS_DIR/5hour-usage.py"
    echo "Removed 5-hour usage script"
fi

# Remove statusLine from settings
if [ -f "$SETTINGS_FILE" ] && command -v jq &> /dev/null; then
    cp "$SETTINGS_FILE" "$SETTINGS_FILE.backup"
    jq 'del(.statusLine)' "$SETTINGS_FILE.backup" > "$SETTINGS_FILE"
    echo "Removed statusLine from settings.json"
else
    echo "Please manually remove the 'statusLine' key from $SETTINGS_FILE"
fi

echo ""
echo "Uninstall complete. Restart Claude Code to apply changes."
