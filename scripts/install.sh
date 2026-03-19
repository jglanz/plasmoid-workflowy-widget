#!/usr/bin/env bash
# Install the WorkFlowy plasmoid widget for KDE Plasma.
#
# Supports both Plasma 5 and Plasma 6 installation paths.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$SCRIPT_DIR/../package"

# Detect Plasma version
if command -v plasmashell &>/dev/null; then
    PLASMA_VERSION=$(plasmashell --version 2>/dev/null | grep -oP '\d+' | head -1)
else
    PLASMA_VERSION="5"
    echo "Warning: Could not detect Plasma version, assuming Plasma 5"
fi

PLUGIN_ID="org.kde.plasma.workflowy"

if [ "${PLASMA_VERSION}" -ge 6 ] 2>/dev/null; then
    # Plasma 6 uses kpackagetool6
    if command -v kpackagetool6 &>/dev/null; then
        echo "Installing for Plasma 6..."
        kpackagetool6 -t Plasma/Applet -i "$PACKAGE_DIR" 2>/dev/null || \
        kpackagetool6 -t Plasma/Applet -u "$PACKAGE_DIR"
    else
        echo "Error: kpackagetool6 not found. Install plasma-sdk."
        exit 1
    fi
else
    # Plasma 5 uses kpackagetool5 or plasmapkg2
    if command -v kpackagetool5 &>/dev/null; then
        echo "Installing for Plasma 5 (kpackagetool5)..."
        kpackagetool5 -t Plasma/Applet -i "$PACKAGE_DIR" 2>/dev/null || \
        kpackagetool5 -t Plasma/Applet -u "$PACKAGE_DIR"
    elif command -v plasmapkg2 &>/dev/null; then
        echo "Installing for Plasma 5 (plasmapkg2)..."
        plasmapkg2 -i "$PACKAGE_DIR" 2>/dev/null || \
        plasmapkg2 -u "$PACKAGE_DIR"
    else
        echo "Error: No Plasma package tool found. Install plasma-sdk."
        exit 1
    fi
fi

echo "Installed successfully!"
echo ""
echo "To test standalone:  plasmoidviewer -a $PLUGIN_ID"
echo "To add to desktop:   Right-click desktop > Add Widgets > WorkFlowy Widget"
echo "To add to panel:     Right-click panel > Add Widgets > WorkFlowy Widget"
