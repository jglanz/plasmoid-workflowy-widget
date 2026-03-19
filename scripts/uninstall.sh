#!/usr/bin/env bash
# Uninstall the WorkFlowy plasmoid widget.
set -euo pipefail

PLUGIN_ID="org.kde.plasma.workflowy"

# Detect Plasma version
if command -v plasmashell &>/dev/null; then
    PLASMA_VERSION=$(plasmashell --version 2>/dev/null | grep -oP '\d+' | head -1)
else
    PLASMA_VERSION="5"
fi

if [ "${PLASMA_VERSION}" -ge 6 ] 2>/dev/null; then
    if command -v kpackagetool6 &>/dev/null; then
        echo "Removing for Plasma 6..."
        kpackagetool6 -t Plasma/Applet -r "$PLUGIN_ID"
    fi
else
    if command -v kpackagetool5 &>/dev/null; then
        echo "Removing for Plasma 5..."
        kpackagetool5 -t Plasma/Applet -r "$PLUGIN_ID"
    elif command -v plasmapkg2 &>/dev/null; then
        plasmapkg2 -r "$PLUGIN_ID"
    fi
fi

echo "Uninstalled successfully."
